using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosReportStore(CosmosOptions options) : IReportStore, IDisposable
{
    private readonly Lazy<CosmosClient> _client = new(() => new CosmosClient(
        options.Endpoint, options.Key, new CosmosClientOptions
        {
            ConnectionMode = ConnectionMode.Gateway,
            LimitToEndpoint = true,
            UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
        }));
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;

    public async Task CreateAsync(ReportDocument report, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        await container.CreateItemAsync(report, new PartitionKey(report.Id), cancellationToken: cancellationToken);
    }

    private async Task<Container> ContainerAsync(CancellationToken cancellationToken)
    {
        if (_container is not null)
        {
            return _container;
        }
        if (!options.CreateIfMissing)
        {
            return _container = _client.Value.GetContainer(options.Database, "reports");
        }
        await _createLock.WaitAsync(cancellationToken);
        try
        {
            if (_container is null)
            {
                Database database = await _client.Value.CreateDatabaseIfNotExistsAsync(
                    options.Database, cancellationToken: cancellationToken);
                _container = await database.CreateContainerIfNotExistsAsync(
                    new ContainerProperties("reports", "/id"), cancellationToken: cancellationToken);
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
