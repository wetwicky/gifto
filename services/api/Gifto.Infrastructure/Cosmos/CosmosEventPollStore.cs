using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosEventPollStore : IEventPollStore, IDisposable
{
    private readonly CosmosOptions _options;
    private readonly Lazy<CosmosClient> _client;
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;

    public CosmosEventPollStore(CosmosOptions options)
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

    public async Task<StoredEventPoll> CreateAsync(EventPollDocument poll, CancellationToken cancellationToken)
    {
        if (!IsPoll(poll)) throw new ArgumentException("Expected a poll in its own partition.", nameof(poll));
        var response = await (await ContainerAsync(cancellationToken)).CreateItemAsync(poll,
            new PartitionKey(poll.ListId), cancellationToken: cancellationToken);
        return new StoredEventPoll(response.Resource, response.ETag);
    }

    public async Task<StoredEventPoll?> FindAsync(string id, CancellationToken cancellationToken)
    {
        try
        {
            var response = await (await ContainerAsync(cancellationToken)).ReadItemAsync<EventPollDocument>(
                id, new PartitionKey(id), cancellationToken: cancellationToken);
            return IsPoll(response.Resource) ? new StoredEventPoll(response.Resource, response.ETag) : null;
        }
        catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.NotFound) { return null; }
    }

    public async Task<IReadOnlyList<string>> FindIdsByParticipantAsync(string userId, CancellationToken cancellationToken)
    {
        var query = new QueryDefinition(
            "SELECT VALUE c.id FROM c WHERE c.type = \"eventPoll\" AND ARRAY_CONTAINS(c.participantIds, @userId)")
            .WithParameter("@userId", userId);
        var ids = new List<string>();
        using var iterator = (await ContainerAsync(cancellationToken)).GetItemQueryIterator<string>(query);
        while (iterator.HasMoreResults) ids.AddRange(await iterator.ReadNextAsync(cancellationToken));
        return ids;
    }

    public Task<bool> TryReplaceAsync(StoredEventPoll current, EventPollDocument updated, CancellationToken cancellationToken) =>
        IsPoll(updated) && current.Poll.Id == updated.Id
            ? ReplaceAsync(current, updated, cancellationToken)
            : Task.FromResult(false);

    public Task<bool> TryFinalizeAsync(StoredEventPoll current, EventDocument result, CancellationToken cancellationToken) =>
        result.Type == "giftEvent" && result.Id == current.Poll.Id && result.ListId == current.Poll.ListId
            ? ReplaceAsync(current, result, cancellationToken)
            : Task.FromResult(false);

    private async Task<bool> ReplaceAsync<T>(StoredEventPoll current, T updated, CancellationToken cancellationToken)
    {
        if (!IsPoll(current.Poll)) return false;
        try
        {
            await (await ContainerAsync(cancellationToken)).ReplaceItemAsync(updated, current.Poll.Id,
                new PartitionKey(current.Poll.ListId), new ItemRequestOptions { IfMatchEtag = current.ETag }, cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.PreconditionFailed or HttpStatusCode.NotFound)
        {
            return false;
        }
    }

    private static bool IsPoll(EventPollDocument item) =>
        item.Type == "eventPoll" && !string.IsNullOrWhiteSpace(item.Id) && item.Id == item.ListId;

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
        finally { _createLock.Release(); }
    }

    public void Dispose()
    {
        if (_client.IsValueCreated) _client.Value.Dispose();
        _createLock.Dispose();
    }
}
