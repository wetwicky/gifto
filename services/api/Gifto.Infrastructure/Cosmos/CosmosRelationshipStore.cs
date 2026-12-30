using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

/// <summary>The relationships container is partitioned by /id.</summary>
public sealed class CosmosRelationshipStore : IRelationshipStore, IConditionalRelationshipDelete, IDisposable
{
    private const string ContainerName = "relationships";
    private readonly CosmosOptions _options;
    private readonly Lazy<CosmosClient> _client;
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;

    public CosmosRelationshipStore(CosmosOptions options)
    {
        _options = options;
        _client = new Lazy<CosmosClient>(() => new CosmosClient(
            options.Endpoint,
            options.Key,
            new CosmosClientOptions
            {
                ConnectionMode = ConnectionMode.Gateway,
                LimitToEndpoint = true,
                UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
            }));
    }

    public async Task<StoredRelationship?> FindAsync(string id, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReadItemAsync<RelationshipDocument>(id, new PartitionKey(id), cancellationToken: cancellationToken);
            return new StoredRelationship(response.Resource, response.ETag);
        }
        catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }
    }

    public async Task<bool> TryCreateAsync(RelationshipDocument relationship, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            await container.CreateItemAsync(relationship, new PartitionKey(relationship.Id), cancellationToken: cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.Conflict)
        {
            return false;
        }
    }

    public async Task<bool> TryReplaceAsync(RelationshipDocument relationship, string etag, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            await container.ReplaceItemAsync(
                relationship,
                relationship.Id,
                new PartitionKey(relationship.Id),
                new ItemRequestOptions { IfMatchEtag = etag },
                cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.PreconditionFailed or HttpStatusCode.NotFound)
        {
            return false;
        }
    }

    public async Task<bool> TryDeleteAsync(string id, string etag, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            await container.DeleteItemAsync<RelationshipDocument>(
                id, new PartitionKey(id), new ItemRequestOptions { IfMatchEtag = etag }, cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.PreconditionFailed or HttpStatusCode.NotFound)
        {
            return false;
        }
    }

    public async Task<IReadOnlyList<RelationshipDocument>> FindPendingForEmailAsync(string email, CancellationToken cancellationToken)
        => await FindForEmailAsync(email, "pending", cancellationToken);

    public async Task<IReadOnlyList<RelationshipDocument>> FindConnectedForEmailAsync(string email, CancellationToken cancellationToken)
        => await FindForEmailAsync(email, "connected", cancellationToken);

    public async Task<IReadOnlyList<RelationshipDocument>> FindForExportAsync(string userId, string? verifiedEmail, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition(
            "SELECT * FROM c WHERE c.firstUserId = @userId OR c.secondUserId = @userId " +
            "OR c.firstToSecond.senderId = @userId OR c.secondToFirst.senderId = @userId " +
            "OR (@email != null AND (c.firstEmail = @email OR c.secondEmail = @email))")
            .WithParameter("@userId", userId)
            .WithParameter("@email", verifiedEmail);
        var results = new List<RelationshipDocument>();
        using var iterator = container.GetItemQueryIterator<RelationshipDocument>(query);
        while (iterator.HasMoreResults)
        {
            results.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }
        return results;
    }

    private async Task<IReadOnlyList<RelationshipDocument>> FindForEmailAsync(string email, string status, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition(
            "SELECT * FROM c WHERE c.status = @status AND (c.firstEmail = @email OR c.secondEmail = @email)")
            .WithParameter("@status", status)
            .WithParameter("@email", email);
        var results = new List<RelationshipDocument>();
        using var iterator = container.GetItemQueryIterator<RelationshipDocument>(query);
        while (iterator.HasMoreResults)
        {
            results.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }

        return results;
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
                    _options.Database, cancellationToken: cancellationToken);
                _container = await database.CreateContainerIfNotExistsAsync(
                    new ContainerProperties(ContainerName, "/id"), cancellationToken: cancellationToken);
            }

            return _container;
        }
        finally
        {
            _createLock.Release();
        }
    }
}
