using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

/// <summary>The <c>lists</c> container, partitioned by <c>/listId</c> (ADR 0002).</summary>
public sealed class CosmosListStore : IListStore, IDisposable
{
    private const string ContainerName = "lists";
    private const string ActiveListsOfOwner =
        "c.type = \"list\" AND c.ownerId = @ownerId AND c.status = \"active\"";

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

    public void Dispose()
    {
        if (_client.IsValueCreated)
        {
            _client.Value.Dispose();
        }

        _createLock.Dispose();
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
