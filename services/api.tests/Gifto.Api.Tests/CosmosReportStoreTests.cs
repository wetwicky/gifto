using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class CosmosReportStoreTests
{
    [Fact]
    public async Task ExportReturnsOnlyReportsCreatedByTheRequestedReporter()
    {
        var options = new CosmosOptions
        {
            Endpoint = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT") ?? "http://localhost:8081/",
            Key = "ZW11bGF0b3I=",
            CreateIfMissing = true,
        };
        using var store = new CosmosReportStore(options);
        var id = Guid.NewGuid().ToString("N");
        var mine = new ReportDocument(id, "report", "reporter-" + id, "user", "subject",
            "reason", "pending", DateTimeOffset.UtcNow);
        var other = mine with { Id = Guid.NewGuid().ToString("N"), ReporterId = "other-" + id };
        await store.CreateAsync(mine, CancellationToken.None);
        await store.CreateAsync(other, CancellationToken.None);
        Assert.Equal(id, Assert.Single(await store.ListByReporterAsync(mine.ReporterId, CancellationToken.None)).Id);
        Assert.Empty(await store.ListByReporterAsync("missing-" + id, CancellationToken.None));
    }
}
