using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

/// <summary>Events use their own partitions in the existing lists container.</summary>
public sealed class CosmosEventStore : IEventStore, IDisposable
{
    private readonly CosmosOptions _options;
    private readonly Lazy<CosmosClient> _client;
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;

    public CosmosEventStore(CosmosOptions options)
    {
        _options = options;
        _client = new Lazy<CosmosClient>(() => new CosmosClient(options.Endpoint, options.Key,
            new CosmosClientOptions
            {
                ConnectionMode = ConnectionMode.Gateway,
                LimitToEndpoint = true,
                UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
            }));
    }

    public async Task<StoredEvent> CreateAsync(EventDocument item, CancellationToken cancellationToken)
    {
        if (!IsEvent(item)) throw new ArgumentException("Expected an event in its own partition.", nameof(item));
        var container = await ContainerAsync(cancellationToken);
        var response = await container.CreateItemAsync(item, new PartitionKey(item.ListId), cancellationToken: cancellationToken);
        return new StoredEvent(response.Resource, response.ETag);
    }

    public async Task<StoredEvent?> FindAsync(string id, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReadItemAsync<EventDocument>(id, new PartitionKey(id), cancellationToken: cancellationToken);
            return IsEvent(response.Resource) ? new StoredEvent(response.Resource, response.ETag) : null;
        }
        catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }
    }

    public async Task<IReadOnlyList<string>> FindIdsByParticipantAsync(string userId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition(
            "SELECT VALUE c.id FROM c WHERE c.type = \"giftEvent\" AND ARRAY_CONTAINS(c.participantIds, @userId)")
            .WithParameter("@userId", userId);
        var ids = new List<string>();
        using var iterator = container.GetItemQueryIterator<string>(query);
        while (iterator.HasMoreResults) ids.AddRange(await iterator.ReadNextAsync(cancellationToken));
        return ids;
    }

    public async Task<bool> TryFenceAsync(StoredEvent item, CancellationToken cancellationToken)
        => await TryReplaceAsync(item, item.Event, cancellationToken);

    public async Task<bool> TryAssignDrawAsync(StoredEvent item, string occurrence, IReadOnlyDictionary<string, string> assignments,
        CancellationToken cancellationToken)
    {
        var draws = item.Event.Draws is null
            ? new Dictionary<string, IReadOnlyDictionary<string, string>>(StringComparer.Ordinal)
            : new Dictionary<string, IReadOnlyDictionary<string, string>>(item.Event.Draws, StringComparer.Ordinal);
        if (!draws.TryAdd(occurrence, assignments)) return false;
        return await TryReplaceAsync(item, item.Event with { Draws = draws }, cancellationToken);
    }

    private async Task<bool> TryReplaceAsync(StoredEvent item, EventDocument updated, CancellationToken cancellationToken)
    {
        if (!IsEvent(item.Event) || !IsEvent(updated) || item.Event.Id != updated.Id) return false;
        var container = await ContainerAsync(cancellationToken);
        try
        {
            await container.ReplaceItemAsync(updated, item.Event.Id, new PartitionKey(item.Event.ListId),
                new ItemRequestOptions { IfMatchEtag = item.ETag }, cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.PreconditionFailed or HttpStatusCode.NotFound)
        {
            return false;
        }

    }

    private static bool IsEvent(EventDocument item) =>
        item.Type == "giftEvent" && !string.IsNullOrWhiteSpace(item.Id) && item.Id == item.ListId;

    private async Task<Container> ContainerAsync(CancellationToken cancellationToken)
    {
        if (_container is not null) return _container;
        if (!_options.CreateIfMissing) return _container = _client.Value.GetContainer(_options.Database, "lists");
        await _createLock.WaitAsync(cancellationToken);
        try
        {
            if (_container is null)
            {
                Database database = await _client.Value.CreateDatabaseIfNotExistsAsync(_options.Database, cancellationToken: cancellationToken);
                _container = await database.CreateContainerIfNotExistsAsync(new ContainerProperties("lists", "/listId"),
                    cancellationToken: cancellationToken);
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
        if (_client.IsValueCreated) _client.Value.Dispose();
        _createLock.Dispose();
    }
}
