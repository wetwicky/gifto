using System.Text.Json;
using Gifto.Infrastructure.Cosmos;
using Microsoft.Azure.Cosmos;

namespace Gifto.Api.Tests;

/// <summary>
/// US-GFT-14: the Cosmos DB <c>lists</c> store (design §3), against the Cosmos
/// DB emulator (COSMOS_EMULATOR_ENDPOINT, default http://localhost:8081/).
/// </summary>
public sealed class CosmosListStoreTests : IDisposable
{
    // The well-known key of the local Cosmos DB emulator, not a secret.
    private const string EmulatorKey = "ZW11bGF0b3I=";

    private readonly CosmosOptions _options = new()
    {
        Endpoint = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT") ?? "http://localhost:8081/",
        Key = EmulatorKey,
        CreateIfMissing = true,
    };

    private readonly CosmosListStore _store;
    private readonly CosmosClient _cosmos;

    public CosmosListStoreTests()
    {
        _store = new CosmosListStore(_options);
        _cosmos = new CosmosClient(
            _options.Endpoint,
            _options.Key,
            new CosmosClientOptions
            {
                ConnectionMode = ConnectionMode.Gateway,
                LimitToEndpoint = true,
                UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
            });
    }

    public void Dispose()
    {
        _store.Dispose();
        _cosmos.Dispose();
    }

    [Fact]
    public async Task TheListsContainer_IsPartitionedByListId()
    {
        await _store.FindAsync(Guid.NewGuid().ToString("D"), CancellationToken.None);

        var container = await _cosmos.GetContainer(_options.Database, "lists").ReadContainerAsync();

        Assert.Equal("/listId", container.Resource.PartitionKeyPath);
    }

    [Fact]
    public async Task CreateAndFind_RoundTripTheDocument_WithItsCosmosETag()
    {
        var list = NewList(NewOwner(), "No\u00EBl");

        var created = await _store.CreateAsync(list, CancellationToken.None);
        var found = await _store.FindAsync(list.Id, CancellationToken.None);

        Assert.StartsWith("\"", created.ETag);
        Assert.NotNull(found);
        Assert.Equal(created.ETag, found.ETag);
        Assert.Equal(list.Name, found.List.Name);
        Assert.Equal(list.OwnerId, found.List.OwnerId);
        Assert.Equal(list.ListId, found.List.ListId);
        Assert.Equal(list.CreatedAt, found.List.CreatedAt);
        Assert.Equal(list.UpdatedAt, found.List.UpdatedAt);
        Assert.Empty(found.List.Grants);
        Assert.Null(await _store.FindAsync(Guid.NewGuid().ToString("D"), CancellationToken.None));
    }

    [Fact]
    public async Task ListAndCount_OnlySeeTheActiveListsOfTheOwner()
    {
        var owner = NewOwner();
        var active = await _store.CreateAsync(NewList(owner, "No\u00EBl"), CancellationToken.None);
        await _store.CreateAsync(NewList(owner, "Supprim\u00E9e") with { Status = "deleting" }, CancellationToken.None);
        await _store.CreateAsync(NewList(owner, "Un souhait") with { Type = "wish" }, CancellationToken.None);
        await _store.CreateAsync(NewList(NewOwner(), "Autre"), CancellationToken.None);

        var listed = await _store.ListActiveByOwnerAsync(owner, CancellationToken.None);

        Assert.Equal([active.List.Id], listed.Select(stored => stored.List.Id));
        Assert.Equal(1, await _store.CountActiveByOwnerAsync(owner, CancellationToken.None));
    }

    [Fact]
    public async Task TryReplace_WritesOnlyIfTheCosmosETagIsUnchanged_AndReportsAMissingList()
    {
        var created = await _store.CreateAsync(NewList(NewOwner(), "No\u00EBl"), CancellationToken.None);
        var renamed = created.List with { Name = "No\u00EBl 2026" };

        var stale = await _store.TryReplaceAsync(renamed, "\"stale\"", CancellationToken.None);
        var replaced = await _store.TryReplaceAsync(renamed, created.ETag, CancellationToken.None);
        var again = await _store.TryReplaceAsync(renamed, created.ETag, CancellationToken.None);
        var missing = await _store.TryReplaceAsync(NewList(NewOwner(), "Absente"), created.ETag, CancellationToken.None);

        Assert.Null(stale.List);
        Assert.False(stale.NotFound);
        Assert.Equal("No\u00EBl 2026", replaced.List?.List.Name);
        Assert.NotEqual(created.ETag, replaced.List?.ETag);
        Assert.Null(again.List);
        Assert.False(again.NotFound);
        Assert.Null(missing.List);
        Assert.True(missing.NotFound);
    }

    private static string NewOwner() => Guid.NewGuid().ToString("N") + Guid.NewGuid().ToString("N");

    private static ListDocument NewList(string ownerId, string name)
    {
        var id = Guid.NewGuid().ToString("D");
        var now = new DateTimeOffset(2026, 12, 25, 22, 10, 3, 512, TimeSpan.Zero);
        return new ListDocument(id, id, "list", ownerId, name, [], "active", now, now);
    }
}
