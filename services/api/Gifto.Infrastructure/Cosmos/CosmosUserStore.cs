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

        // Unique key /authUid is scoped to one logical partition (/id), so it
        // can't stop a second profile on its own: look the account up first.
        var query = new QueryDefinition("SELECT VALUE COUNT(1) FROM c WHERE c.authUid = @authUid")
            .WithParameter("@authUid", user.AuthUid);
        using var iterator = container.GetItemQueryIterator<int>(query);
        while (iterator.HasMoreResults)
        {
            var page = await iterator.ReadNextAsync(cancellationToken);
            if (page.Any(count => count > 0))
            {
                return false;
            }
        }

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
                var properties = new ContainerProperties(ContainerName, "/id")
                {
                    UniqueKeyPolicy = new UniqueKeyPolicy { UniqueKeys = { new UniqueKey { Paths = { "/authUid" } } } },
                };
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
