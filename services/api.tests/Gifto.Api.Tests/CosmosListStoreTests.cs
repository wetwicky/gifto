using System.Text.Json;
using Gifto.Infrastructure.Cosmos;
using Microsoft.Azure.Cosmos;

namespace Gifto.Api.Tests;

/// <summary>
/// Tests for the Cosmos DB <c>lists</c> store against the Cosmos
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
    public async Task GrantDiscoveryIsScopedAndConditionalRevocationFencesStaleReads()
    {
        var owner = NewOwner();
        var marie = NewOwner();
        var alex = NewOwner();
        var list = await _store.CreateAsync(NewList(owner, "Anniversaire") with
        {
            Grants = [marie],
            GrantVersions = new Dictionary<string, string> { [marie] = "generation-1" },
        }, CancellationToken.None);
        Assert.Equal("generation-1", (await _store.FindAsync(list.List.Id, CancellationToken.None))!.List.GrantVersions![marie]);
        await _store.CreateAsync(NewList(owner, "Private"), CancellationToken.None);
        await _store.CreateAsync(NewList(owner, "Deleting") with { Grants = [marie], Status = "deleting" }, CancellationToken.None);
        Assert.Equal([list.List.Id], (await _store.ListActiveGrantedToAsync(marie, CancellationToken.None)).Select(s => s.List.Id));
        Assert.Empty(await _store.ListActiveGrantedToAsync(alex, CancellationToken.None));
        using var otherInstance = new CosmosListStore(_options);
        var stale = await otherInstance.FindAsync(list.List.Id, CancellationToken.None);
        var revoked = await _store.TryReplaceAsync(list.List with { Grants = [] }, list.ETag, CancellationToken.None);
        Assert.NotNull(revoked.List);
        Assert.Null((await otherInstance.TryReplaceAsync(stale!.List, stale.ETag, CancellationToken.None)).List);
        Assert.Empty((await _store.FindAsync(list.List.Id, CancellationToken.None))!.List.Grants);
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
    public async Task AccountCleanupDiscovery_IncludesHiddenAndUnknownStatusesOnlyForOwnerLists()
    {
        var owner = NewOwner();
        var active = await _store.CreateAsync(NewList(owner, "Active"), CancellationToken.None);
        var hidden = await _store.CreateAsync(NewList(owner, "Hidden") with { Status = "deleting" }, CancellationToken.None);
        var unknown = await _store.CreateAsync(NewList(owner, "Unknown") with { Status = "archived" }, CancellationToken.None);
        await _store.CreateAsync(NewList(owner, "Not a list") with { Type = "wish" }, CancellationToken.None);
        await _store.CreateAsync(NewList(NewOwner(), "Another owner"), CancellationToken.None);

        var found = await _store.ListForAccountCleanupAsync(owner, CancellationToken.None);

        Assert.Equal(
            new[] { active.List.Id, hidden.List.Id, unknown.List.Id }.Order(StringComparer.Ordinal),
            found.Select(list => list.Id).Order(StringComparer.Ordinal));
    }

    [Fact]
    public async Task AccountGrantCleanupDiscovery_IncludesHiddenListsAndOrphanedVersions()
    {
        var user = NewOwner();
        var other = NewOwner();
        var granted = await _store.CreateAsync(NewList(other, "Granted") with { Grants = [user] }, CancellationToken.None);
        var hidden = await _store.CreateAsync(NewList(other, "Hidden") with
        {
            Status = "deleting",
            GrantVersions = new Dictionary<string, string> { [user] = "old" },
        }, CancellationToken.None);
        await _store.CreateAsync(NewList(other, "Unrelated") with { Grants = [other] }, CancellationToken.None);
        await _store.CreateAsync(NewList(other, "Not a list") with { Type = "wish", Grants = [user] }, CancellationToken.None);

        var found = await _store.ListForAccountGrantCleanupAsync(user, CancellationToken.None);

        Assert.Equal(
            new[] { granted.List.Id, hidden.List.Id }.Order(StringComparer.Ordinal),
            found.Select(list => list.Id).Order(StringComparer.Ordinal));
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

    [Fact]
    public async Task TryReplace_WithDeletingSince_PersistsTimestampAndHidesList()
    {
        var owner = NewOwner();
        var created = await _store.CreateAsync(NewList(owner, "Noël"), CancellationToken.None);
        var hidingAt = new DateTimeOffset(2026, 12, 26, 18, 2, 41, 118, TimeSpan.Zero);

        var hidden = await _store.TryReplaceAsync(
            created.List with { Status = "deleting", DeletingSince = hidingAt },
            created.ETag,
            CancellationToken.None);

        Assert.NotNull(hidden.List);
        Assert.Equal("deleting", hidden.List.List.Status);
        Assert.Equal(hidingAt, hidden.List.List.DeletingSince);
        Assert.Equal(created.List.UpdatedAt, hidden.List.List.UpdatedAt);
        Assert.Empty(await _store.ListActiveByOwnerAsync(owner, CancellationToken.None));
        Assert.Equal(0, await _store.CountActiveByOwnerAsync(owner, CancellationToken.None));
    }

    [Fact]
    public async Task Cascade_DeletesWishesSeededReservationsAndTheListDocument()
    {
        var list = (await _store.CreateAsync(
            NewList(NewOwner(), "Noël") with { Grants = ["grantee-1"] },
            CancellationToken.None)).List;
        var container = _cosmos.GetContainer(_options.Database, "lists");
        var partition = new PartitionKey(list.ListId);

        var wish1 = Guid.NewGuid().ToString("D");
        var wish2 = Guid.NewGuid().ToString("D");
        await container.CreateItemAsync(new { id = wish1, listId = list.ListId, type = "wish", name = "Livre" }, partition);
        await container.CreateItemAsync(new { id = wish2, listId = list.ListId, type = "wish", name = "Tasse" }, partition);
        await container.CreateItemAsync(new { id = "res:" + wish1, listId = list.ListId, type = "reservation", wishId = wish1 }, partition);

        var childIds = await _store.ListChildIdsAsync(list.ListId, CancellationToken.None);

        Assert.Equal(3, childIds.Count);
        Assert.DoesNotContain(list.ListId, childIds);
        Assert.Contains(wish1, childIds);
        Assert.Contains(wish2, childIds);
        Assert.Contains("res:" + wish1, childIds);

        await _store.DeleteManyAsync(list.ListId, childIds, CancellationToken.None);
        await _store.DeleteIfExistsAsync(list.ListId, list.ListId, CancellationToken.None);

        Assert.Empty(await _store.ListChildIdsAsync(list.ListId, CancellationToken.None));
        Assert.Null(await _store.FindAsync(list.ListId, CancellationToken.None));
    }

    [Fact]
    public async Task Cascade_WithMoreThan100Children_DeletesAllAcrossMultipleBatches()
    {
        var list = (await _store.CreateAsync(NewList(NewOwner(), "Grande liste"), CancellationToken.None)).List;
        var container = _cosmos.GetContainer(_options.Database, "lists");
        var partition = new PartitionKey(list.ListId);

        // 200 wishes + 200 reservations = 400 children (4 batches of 100).
        for (var i = 0; i < 4; i++)
        {
            var batch = container.CreateTransactionalBatch(partition);
            for (var j = 0; j < 50; j++)
            {
                var wishId = Guid.NewGuid().ToString("D");
                batch.CreateItem(new { id = wishId, listId = list.ListId, type = "wish", name = $"Wish {i}-{j}" });
                batch.CreateItem(new { id = "res:" + wishId, listId = list.ListId, type = "reservation", wishId });
            }

            using var resp = await batch.ExecuteAsync();
            Assert.True(resp.IsSuccessStatusCode);
        }

        var childIds = await _store.ListChildIdsAsync(list.ListId, CancellationToken.None);
        Assert.Equal(400, childIds.Count);

        await _store.DeleteManyAsync(list.ListId, childIds, CancellationToken.None);
        await _store.DeleteIfExistsAsync(list.ListId, list.ListId, CancellationToken.None);

        Assert.Empty(await _store.ListChildIdsAsync(list.ListId, CancellationToken.None));
        Assert.Null(await _store.FindAsync(list.ListId, CancellationToken.None));
    }

    [Fact]
    public async Task DeleteMany_WhenOneIdInBatchIsAlreadyGone_FallsBackAndDeletesTheRest()
    {
        var list = (await _store.CreateAsync(NewList(NewOwner(), "Noël"), CancellationToken.None)).List;
        var container = _cosmos.GetContainer(_options.Database, "lists");
        var partition = new PartitionKey(list.ListId);
        var wishId = Guid.NewGuid().ToString("D");
        await container.CreateItemAsync(new { id = wishId, listId = list.ListId, type = "wish", name = "Livre" }, partition);

        await _store.DeleteManyAsync(list.ListId, [wishId, Guid.NewGuid().ToString("D")], CancellationToken.None);
        await _store.DeleteIfExistsAsync(list.ListId, list.ListId, CancellationToken.None);
        await _store.DeleteIfExistsAsync(list.ListId, list.ListId, CancellationToken.None);

        Assert.Empty(await _store.ListChildIdsAsync(list.ListId, CancellationToken.None));
        Assert.Null(await _store.FindAsync(list.ListId, CancellationToken.None));
    }

    private static string NewOwner() => Guid.NewGuid().ToString("N") + Guid.NewGuid().ToString("N");

    private static ListDocument NewList(string ownerId, string name)
    {
        var id = Guid.NewGuid().ToString("D");
        var now = new DateTimeOffset(2026, 12, 25, 22, 10, 3, 512, TimeSpan.Zero);
        return new ListDocument(id, id, "list", ownerId, name, [], "active", now, now);
    }
}
