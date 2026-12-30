using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosReservationStore(CosmosOptions options) : IReservationStore, IDisposable
{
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
        var container = _client.Value.GetContainer(options.Database, "lists");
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
        var container = _client.Value.GetContainer(options.Database, "lists");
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

    public async Task<bool> TryCancelAsync(string listId, string wishId, string reserverId, string token, CancellationToken cancellationToken)
    {
        var container = _client.Value.GetContainer(options.Database, "lists");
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
        var container = _client.Value.GetContainer(options.Database, "lists");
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

    public void Dispose()
    {
        if (_client.IsValueCreated)
        {
            _client.Value.Dispose();
        }
    }
}
