using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosReservationStore(CosmosOptions options) : IReservationStore, IDisposable
{
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;
    private readonly Lazy<CosmosClient> _client = new(() => new CosmosClient(
        options.Endpoint,
        options.Key,
        new CosmosClientOptions
        {
            ConnectionMode = ConnectionMode.Gateway,
            LimitToEndpoint = true,
            UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
        }));

    public async Task<IReadOnlyList<ReservationDocument>> ListAsync(string listId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition("SELECT * FROM c WHERE c.type = 'reservation'");
        using var iterator = container.GetItemQueryIterator<ReservationDocument>(
            query, requestOptions: new QueryRequestOptions { PartitionKey = new PartitionKey(listId) });
        var reservations = new List<ReservationDocument>();
        while (iterator.HasMoreResults)
        {
            reservations.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }
        return reservations;
    }

    public async Task<IReadOnlyList<ReservationDocument>> ListForReserverAsync(string reserverId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition("SELECT * FROM c WHERE c.type = 'reservation' AND c.reserverId = @reserverId")
            .WithParameter("@reserverId", reserverId);
        using var iterator = container.GetItemQueryIterator<ReservationDocument>(query);
        var reservations = new List<ReservationDocument>();
        while (iterator.HasMoreResults)
        {
            reservations.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }
        return reservations;
    }

    public async Task<IReadOnlyList<ReservationDocument>> ListVisibleForOwnerAsync(string listId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var key = new PartitionKey(listId);
        var visible = new List<ReservationDocument>();
        foreach (var candidate in await ListAsync(listId, cancellationToken))
        {
            try
            {
                var current = await container.ReadItemAsync<ReservationDocument>(candidate.Id, key, cancellationToken: cancellationToken);
                if (current.Resource.Type != "reservation" || current.Resource.Visibility is not ("anonymous" or "full"))
                {
                    continue;
                }
                await container.ReplaceItemAsync(current.Resource, current.Resource.Id, key,
                    new ItemRequestOptions { IfMatchEtag = current.ETag }, cancellationToken);
                visible.Add(current.Resource);
            }
            catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.PreconditionFailed)
            {
                // A concurrent cancellation or visibility change must not expose stale data.
            }
        }
        return visible;
    }

    public async Task<bool> TrySetVisibilityAsync(string listId, string wishId, string reserverId, string token, string visibility, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var key = new PartitionKey(listId);
        var id = "res:" + wishId;
        try
        {
            var stored = await container.ReadItemAsync<ReservationDocument>(id, key, cancellationToken: cancellationToken);
            if (stored.Resource.ReserverId != reserverId || stored.Resource.Type != "reservation" || stored.Resource.Token != token)
            {
                return false;
            }
            await container.ReplaceItemAsync(stored.Resource with { Visibility = visibility }, id, key,
                new ItemRequestOptions { IfMatchEtag = stored.ETag }, cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.PreconditionFailed)
        {
            return false;
        }
    }

    public async Task<bool> TryCancelAsync(string listId, string wishId, string reserverId, string token, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var key = new PartitionKey(listId);
        var id = "res:" + wishId;
        try
        {
            var stored = await container.ReadItemAsync<ReservationDocument>(id, key, cancellationToken: cancellationToken);
            if (stored.Resource.ReserverId != reserverId || stored.Resource.Type != "reservation" ||
                stored.Resource.Token != token)
            {
                return false;
            }
            await container.DeleteItemAsync<ReservationDocument>(id, key,
                new ItemRequestOptions { IfMatchEtag = stored.ETag }, cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.PreconditionFailed)
        {
            return false;
        }
    }

    public async Task<ReservationCreateOutcome> TryCreateAsync(
        StoredList list,
        StoredWish wish,
        ReservationDocument reservation,
        CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        using var result = await container.CreateTransactionalBatch(new PartitionKey(list.List.Id))
            .ReplaceItem(list.List.Id, list.List, new TransactionalBatchItemRequestOptions { IfMatchEtag = list.ETag })
            .ReplaceItem(wish.Wish.Id, wish.Wish, new TransactionalBatchItemRequestOptions { IfMatchEtag = wish.ETag })
            .CreateItem(reservation)
            .ExecuteAsync(cancellationToken);

        if (result.IsSuccessStatusCode)
        {
            return ReservationCreateOutcome.Created;
        }

        if (result.Count == 3 && result[2].StatusCode == HttpStatusCode.Conflict)
        {
            return ReservationCreateOutcome.AlreadyReserved;
        }

        if (result.StatusCode is HttpStatusCode.PreconditionFailed or HttpStatusCode.NotFound)
        {
            return ReservationCreateOutcome.Changed;
        }

        throw new InvalidOperationException($"Reservation batch failed with HTTP {(int)result.StatusCode}.");
    }

    private async Task<Container> ContainerAsync(CancellationToken cancellationToken)
    {
        if (_container is not null)
        {
            return _container;
        }
        if (!options.CreateIfMissing)
        {
            return _container = _client.Value.GetContainer(options.Database, "lists");
        }
        await _createLock.WaitAsync(cancellationToken);
        try
        {
            if (_container is null)
            {
                Database database = await _client.Value.CreateDatabaseIfNotExistsAsync(
                    options.Database, cancellationToken: cancellationToken);
                _container = await database.CreateContainerIfNotExistsAsync(
                    new ContainerProperties("lists", "/listId"), cancellationToken: cancellationToken);
            }
            return _container;
        }
        finally
        {
            _createLock.Release();
        }
    }

    public void Dispose()
    {
        if (_client.IsValueCreated)
        {
            _client.Value.Dispose();
        }
        _createLock.Dispose();
    }
}
