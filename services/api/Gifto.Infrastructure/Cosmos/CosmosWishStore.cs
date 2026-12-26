using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

/// <summary>
/// Wish documents in the <c>lists</c> container, partitioned by <c>/listId</c>
/// (ADR 0002, US-GFT-15 design §3).
/// </summary>
public sealed class CosmosWishStore : IWishStore, IDisposable
{
    private const string ContainerName = "lists";
    private const string WishesFilter = "c.type = \"wish\"";
    private const int MaxDeleteAttempts = 3;

    private readonly CosmosOptions _options;
    private readonly Action<string, string, Exception>? _onOrphanReservationDeleteFailed;
    private readonly Lazy<CosmosClient> _client;
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;

    public CosmosWishStore(
        CosmosOptions options,
        Action<string, string, Exception>? onOrphanReservationDeleteFailed = null)
    {
        _options = options;
        _onOrphanReservationDeleteFailed = onOrphanReservationDeleteFailed;
        _client = new Lazy<CosmosClient>(() => new CosmosClient(
            _options.Endpoint,
            _options.Key,
            new CosmosClientOptions
            {
                ConnectionMode = ConnectionMode.Gateway,
                LimitToEndpoint = true,
                UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
            }));
    }

    public async Task<IReadOnlyList<StoredWish>> ListAsync(string listId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition("SELECT * FROM c WHERE " + WishesFilter);
        var options = new QueryRequestOptions { PartitionKey = new PartitionKey(listId) };
        var wishes = new List<StoredWish>();
        using var iterator = container.GetItemQueryIterator<WishDocument>(query, requestOptions: options);
        while (iterator.HasMoreResults)
        {
            foreach (var wish in await iterator.ReadNextAsync(cancellationToken))
            {
                wishes.Add(new StoredWish(wish, ""));
            }
        }

        return wishes;
    }

    public async Task<int> CountAsync(string listId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition("SELECT VALUE COUNT(1) FROM c WHERE " + WishesFilter);
        var options = new QueryRequestOptions { PartitionKey = new PartitionKey(listId) };
        using var iterator = container.GetItemQueryIterator<int>(query, requestOptions: options);
        var count = 0;
        while (iterator.HasMoreResults)
        {
            count += (await iterator.ReadNextAsync(cancellationToken)).Sum();
        }

        return count;
    }

    public async Task<StoredWish?> FindAsync(string listId, string wishId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReadItemAsync<WishDocument>(
                wishId,
                new PartitionKey(listId),
                cancellationToken: cancellationToken);
            return new StoredWish(response.Resource, response.ETag);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }
    }

    public async Task<StoredWish> CreateAsync(WishDocument wish, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var response = await container.CreateItemAsync(
            wish,
            new PartitionKey(wish.ListId),
            cancellationToken: cancellationToken);
        return new StoredWish(response.Resource, response.ETag);
    }

    public async Task<WishReplaceOutcome> TryReplaceAsync(
        WishDocument wish,
        string ifMatchETag,
        CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReplaceItemAsync(
                wish,
                wish.Id,
                new PartitionKey(wish.ListId),
                new ItemRequestOptions { IfMatchEtag = ifMatchETag },
                cancellationToken);
            return new WishReplaceOutcome(new StoredWish(response.Resource, response.ETag), NotFound: false);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.PreconditionFailed)
        {
            return new WishReplaceOutcome(null, NotFound: false);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            return new WishReplaceOutcome(null, NotFound: true);
        }
    }

    public async Task<bool> DeleteWithReservationAsync(string listId, string wishId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var partitionKey = new PartitionKey(listId);
        var reservationId = "res:" + wishId;

        for (var attempt = 1; attempt <= MaxDeleteAttempts; attempt++)
        {
            var wish = await FindAsync(listId, wishId, cancellationToken);
            if (wish is null || wish.Wish.Type != "wish")
            {
                return false;
            }

            if (await ExistsAsync(container, reservationId, partitionKey, cancellationToken))
            {
                using var batchResponse = await container.CreateTransactionalBatch(partitionKey)
                    .DeleteItem(wishId)
                    .DeleteItem(reservationId)
                    .ExecuteAsync(cancellationToken);

                if (batchResponse.IsSuccessStatusCode)
                {
                    return true;
                }

                if (batchResponse.StatusCode == HttpStatusCode.NotFound && attempt < MaxDeleteAttempts)
                {
                    continue;
                }

                throw new InvalidOperationException(
                    $"Failed to delete wish {wishId} with reservation in list {listId} (status {(int)batchResponse.StatusCode}).");
            }

            try
            {
                await container.DeleteItemAsync<WishDocument>(wishId, partitionKey, cancellationToken: cancellationToken);
            }
            catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
            {
                return false;
            }

            // Close the race where a reservation was committed between the check and the wish delete (design §3.4).
            await DeleteOrphanReservationAsync(container, listId, wishId, reservationId, partitionKey, cancellationToken);
            return true;
        }

        throw new InvalidOperationException(
            $"Failed to delete wish {wishId} in list {listId} after {MaxDeleteAttempts} attempts.");
    }

    public void Dispose()
    {
        if (_client.IsValueCreated)
        {
            _client.Value.Dispose();
        }

        _createLock.Dispose();
    }

    private static async Task<bool> ExistsAsync(
        Container container,
        string id,
        PartitionKey partitionKey,
        CancellationToken cancellationToken)
    {
        try
        {
            await container.ReadItemAsync<JsonElement>(id, partitionKey, cancellationToken: cancellationToken);
            return true;
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            return false;
        }
    }

    private async Task DeleteOrphanReservationAsync(
        Container container,
        string listId,
        string wishId,
        string reservationId,
        PartitionKey partitionKey,
        CancellationToken cancellationToken)
    {
        for (var attempt = 1; attempt <= 2; attempt++)
        {
            try
            {
                await container.DeleteItemAsync<JsonElement>(
                    reservationId,
                    partitionKey,
                    cancellationToken: cancellationToken);
                return;
            }
            catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
            {
                return;
            }
            catch (CosmosException) when (attempt == 1)
            {
                // Retry once on transient failure before giving up and logging the ids.
            }
            catch (CosmosException exception)
            {
                _onOrphanReservationDeleteFailed?.Invoke(listId, wishId, exception);
                return;
            }
        }
    }

    private async Task<Container> ContainerAsync(CancellationToken cancellationToken)
    {
        if (_container is not null)
        {
            return _container;
        }

        if (!_options.CreateIfMissing)
        {
            return _container = _client.Value.GetContainer(_options.Database, ContainerName);
        }

        await _createLock.WaitAsync(cancellationToken);
        try
        {
            if (_container is null)
            {
                Database database = await _client.Value.CreateDatabaseIfNotExistsAsync(
                    _options.Database,
                    cancellationToken: cancellationToken);
                var properties = new ContainerProperties(ContainerName, "/listId");
                _container = await database.CreateContainerIfNotExistsAsync(
                    properties,
                    cancellationToken: cancellationToken);
            }

            return _container;
        }
        finally
        {
            _createLock.Release();
        }
    }
}
