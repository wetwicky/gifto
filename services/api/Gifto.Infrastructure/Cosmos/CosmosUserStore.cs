using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosUserStore : IUserStore, IDisposable
{
    private const string ContainerName = "users";

    private readonly CosmosOptions _options;
    private readonly Lazy<CosmosClient> _client;
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;

    public CosmosUserStore(CosmosOptions options)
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

    public async Task<bool> TryCreateAsync(UserDocument user, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);

        // The id is derived from the authUid (ADR 0009), so one CreateItem is
        // the uniqueness check: Cosmos answers 409 for the same (id, /id) pair,
        // atomically, even for parallel calls.
        try
        {
            await container.CreateItemAsync(user, new PartitionKey(user.Id), cancellationToken: cancellationToken);
            return true;
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.Conflict)
        {
            return false;
        }
    }

    public async Task<StoredUser?> FindAsync(string id, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReadItemAsync<UserDocument>(id, new PartitionKey(id), cancellationToken: cancellationToken);
            return new StoredUser(response.Resource, response.ETag);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }
    }

    public async Task<StoredUser?> TryReplaceAsync(UserDocument user, string ifMatchETag, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReplaceItemAsync(
                user,
                user.Id,
                new PartitionKey(user.Id),
                new ItemRequestOptions { IfMatchEtag = ifMatchETag },
                cancellationToken);
            return new StoredUser(response.Resource, response.ETag);
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.PreconditionFailed)
        {
            return null;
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
                var properties = new ContainerProperties(ContainerName, "/id");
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
