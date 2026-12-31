using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

/// <summary>The <c>lists</c> container, partitioned by <c>/listId</c> (ADR 0002).</summary>
public sealed class CosmosListStore : IListStore, IAccountOwnedListStore, IAccountGrantedListStore, IDisposable
{
    private const string ContainerName = "lists";
    private const string ActiveListsOfOwner =
        "c.type = \"list\" AND c.ownerId = @ownerId AND c.status = \"active\"";

    public const string ChildIdsQuery = "SELECT VALUE c.id FROM c WHERE c.id != @listId";
    public const int MaxBatchSize = 100;

    private readonly CosmosOptions _options;
    private readonly Lazy<CosmosClient> _client;
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;

    public CosmosListStore(CosmosOptions options)
    {
        _options = options;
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

    public async Task<IReadOnlyList<StoredList>> ListActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition("SELECT * FROM c WHERE " + ActiveListsOfOwner)
            .WithParameter("@ownerId", ownerId);
        var lists = new List<StoredList>();
        using var iterator = container.GetItemQueryIterator<ListDocument>(query);
        while (iterator.HasMoreResults)
        {
            foreach (var list in await iterator.ReadNextAsync(cancellationToken))
            {
                lists.Add(new StoredList(list, ""));
            }
        }

        return lists;
    }

    public async Task<IReadOnlyList<ListDocument>> ListForAccountCleanupAsync(
        string ownerId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition("SELECT * FROM c WHERE c.type = \"list\" AND c.ownerId = @ownerId")
            .WithParameter("@ownerId", ownerId);
        var lists = new List<ListDocument>();
        using var iterator = container.GetItemQueryIterator<ListDocument>(query);
        while (iterator.HasMoreResults)
        {
            lists.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }

        return lists;
    }

    public async Task<IReadOnlyList<ListDocument>> ListForAccountGrantCleanupAsync(
        string userId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition(
            "SELECT * FROM c WHERE c.type = \"list\" AND " +
            "(ARRAY_CONTAINS(c.grants, @userId) OR IS_DEFINED(c.grantVersions[@userId]))")
            .WithParameter("@userId", userId);
        var lists = new List<ListDocument>();
        using var iterator = container.GetItemQueryIterator<ListDocument>(query);
        while (iterator.HasMoreResults)
        {
            lists.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }

        return lists;
    }

    public async Task<int> CountActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition("SELECT VALUE COUNT(1) FROM c WHERE " + ActiveListsOfOwner)
            .WithParameter("@ownerId", ownerId);
        using var iterator = container.GetItemQueryIterator<int>(query);
        var count = 0;
        while (iterator.HasMoreResults)
        {
            count += (await iterator.ReadNextAsync(cancellationToken)).Sum();
        }

        return count;
    }

    public async Task<IReadOnlyList<StoredList>> ListActiveGrantedToAsync(string viewerId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition(
            "SELECT * FROM c WHERE c.type = \"list\" AND c.status = \"active\" AND ARRAY_CONTAINS(c.grants, @viewerId)")
            .WithParameter("@viewerId", viewerId);
        var results = new List<StoredList>();
        using var iterator = container.GetItemQueryIterator<ListDocument>(query);
        while (iterator.HasMoreResults)
        {
            foreach (var list in await iterator.ReadNextAsync(cancellationToken))
            {
                results.Add(new StoredList(list, ""));
            }
        }

        return results;
    }

    public async Task<StoredList?> FindAsync(string listId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReadItemAsync<ListDocument>(listId, new PartitionKey(listId), cancellationToken: cancellationToken);
            return new StoredList(response.Resource, response.ETag);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }
    }

    public async Task<StoredList> CreateAsync(ListDocument list, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var response = await container.CreateItemAsync(list, new PartitionKey(list.ListId), cancellationToken: cancellationToken);
        return new StoredList(response.Resource, response.ETag);
    }

    public async Task<ListReplaceOutcome> TryReplaceAsync(ListDocument list, string ifMatchETag, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReplaceItemAsync(
                list,
                list.Id,
                new PartitionKey(list.ListId),
                new ItemRequestOptions { IfMatchEtag = ifMatchETag },
                cancellationToken);
            return new ListReplaceOutcome(new StoredList(response.Resource, response.ETag), NotFound: false);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.PreconditionFailed)
        {
            return new ListReplaceOutcome(null, NotFound: false);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            return new ListReplaceOutcome(null, NotFound: true);
        }
    }

    public async Task<IReadOnlyList<string>> ListChildIdsAsync(string listId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition(ChildIdsQuery)
            .WithParameter("@listId", listId);
        var ids = new List<string>();
        using var iterator = container.GetItemQueryIterator<string>(
            query,
            requestOptions: new QueryRequestOptions { PartitionKey = new PartitionKey(listId) });
        while (iterator.HasMoreResults)
        {
            ids.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }

        return ids;
    }

    public async Task DeleteManyAsync(string listId, IReadOnlyList<string> ids, CancellationToken cancellationToken)
    {
        if (ids.Count == 0)
        {
            return;
        }

        var container = await ContainerAsync(cancellationToken);
        var partitionKey = new PartitionKey(listId);

        await DeleteInBatchesAsync(
            ids,
            async (batch, ct) =>
            {
                var transactional = container.CreateTransactionalBatch(partitionKey);
                foreach (var id in batch)
                {
                    transactional.DeleteItem(id);
                }

                using var response = await transactional.ExecuteAsync(ct);
                return response.StatusCode;
            },
            (id, ct) => DeleteIfExistsAsync(container, partitionKey, id, ct),
            cancellationToken);
    }

    public async Task DeleteIfExistsAsync(string listId, string id, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        await DeleteIfExistsAsync(container, new PartitionKey(listId), id, cancellationToken);
    }

    /// <summary>
    /// Deletes <paramref name="ids"/> in chunks of at most <see cref="MaxBatchSize"/>.
    /// A batch returning 404 falls back to single-item deletes for that chunk only.
    /// </summary>
    public static async Task DeleteInBatchesAsync(
        IReadOnlyList<string> ids,
        Func<IReadOnlyList<string>, CancellationToken, Task<HttpStatusCode>> executeBatch,
        Func<string, CancellationToken, Task> deleteSingle,
        CancellationToken cancellationToken)
    {
        for (var offset = 0; offset < ids.Count; offset += MaxBatchSize)
        {
            var count = Math.Min(MaxBatchSize, ids.Count - offset);
            var batch = new string[count];
            for (var i = 0; i < count; i++)
            {
                batch[i] = ids[offset + i];
            }

            var status = await executeBatch(batch, cancellationToken);
            if ((int)status >= 200 && (int)status < 300)
            {
                continue;
            }

            if (status == HttpStatusCode.NotFound)
            {
                foreach (var id in batch)
                {
                    await deleteSingle(id, cancellationToken);
                }

                continue;
            }

            throw new InvalidOperationException(
                $"Failed to delete batch of {batch.Length} child document(s) (status {(int)status}).");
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

    private static async Task DeleteIfExistsAsync(
        Container container,
        PartitionKey partitionKey,
        string id,
        CancellationToken cancellationToken)
    {
        try
        {
            await container.DeleteItemAsync<JsonElement>(id, partitionKey, cancellationToken: cancellationToken);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            // Already gone.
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
