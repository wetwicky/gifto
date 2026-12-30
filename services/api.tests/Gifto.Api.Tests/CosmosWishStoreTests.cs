using System.Net;
using System.Text.Json;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;
using Microsoft.Azure.Cosmos;

namespace Gifto.Api.Tests;

/// <summary>
/// Tests for the Cosmos DB wish store in the <c>lists</c> container,
/// against the Cosmos DB emulator (COSMOS_EMULATOR_ENDPOINT, default http://localhost:8081/).
/// </summary>
public sealed class CosmosWishStoreTests : IDisposable
{
    private const string EmulatorKey = "ZW11bGF0b3I=";

    private readonly CosmosOptions _options = new()
    {
        Endpoint = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT") ?? "http://localhost:8081/",
        Key = EmulatorKey,
        CreateIfMissing = true,
    };

    private readonly CosmosListStore _lists;
    private readonly CosmosWishStore _wishes;
    private readonly CosmosClient _cosmos;

    public CosmosWishStoreTests()
    {
        _lists = new CosmosListStore(_options);
        _wishes = new CosmosWishStore(_options);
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
        _wishes.Dispose();
        _lists.Dispose();
        _cosmos.Dispose();
    }

    [Fact]
    public async Task ReportIsStoredForReviewInDedicatedContainer()
    {
        using var store = new CosmosReportStore(_options);
        var id = Guid.NewGuid().ToString("D");
        var report = new ReportDocument(id, "report", NewOwner(), "user", NewOwner(),
            "Concerning content", "pending", DateTimeOffset.UtcNow);
        await store.CreateAsync(report, CancellationToken.None);
        var container = _cosmos.GetContainer(_options.Database, "reports");
        var saved = await container.ReadItemAsync<ReportDocument>(id, new PartitionKey(id));
        Assert.Equal(report, saved.Resource);
    }

    [Fact]
    public async Task ReserverDiscoveryInitializesMissingContainer()
    {
        var name = "gifto-reservations-" + Guid.NewGuid().ToString("N");
        var options = new CosmosOptions
        {
            Endpoint = _options.Endpoint,
            Key = _options.Key,
            Database = name,
            CreateIfMissing = true,
        };
        try
        {
            using var store = new CosmosReservationStore(options);
            Assert.Empty(await store.ListForReserverAsync(NewOwner(), CancellationToken.None));
        }
        finally
        {
            try
            {
                await _cosmos.GetDatabase(name).DeleteAsync();
            }
            catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.NotFound)
            {
            }
        }
    }

    [Fact]
    public async Task ListAndCount_FilterToWishDocumentsInThePartition()
    {
        var listId = Guid.NewGuid().ToString("D");
        var otherListId = Guid.NewGuid().ToString("D");
        var now = new DateTimeOffset(2026, 12, 25, 23, 5, 11, 204, TimeSpan.Zero);

        await _lists.CreateAsync(
            new ListDocument(listId, listId, "list", NewOwner(), "No\u00EBl", [], "active", now, now),
            CancellationToken.None);
        var wish = await _wishes.CreateAsync(NewWish(listId, "Livre de cuisine", "\u00E9dition 2026"), CancellationToken.None);
        await _wishes.CreateAsync(NewWish(otherListId, "Autre liste", null), CancellationToken.None);
        await SeedReservationAsync(listId, wish.Wish.Id);

        var listed = await _wishes.ListAsync(listId, CancellationToken.None);

        Assert.Equal([wish.Wish.Id], listed.Select(stored => stored.Wish.Id));
        Assert.Equal(1, await _wishes.CountAsync(listId, CancellationToken.None));
    }

    [Fact]
    public async Task TryReplace_WritesOnlyIfCosmosETagMatches_AndLeavesReservationUntouched()
    {
        var listId = Guid.NewGuid().ToString("D");
        var created = await _wishes.CreateAsync(NewWish(listId, "Livre de cuisine", null), CancellationToken.None);
        await SeedReservationAsync(listId, created.Wish.Id);
        var updated = created.Wish with { Name = "Livre de p\u00E2tisserie", UpdatedAt = created.Wish.UpdatedAt.AddMinutes(1) };

        var stale = await _wishes.TryReplaceAsync(updated, "\"stale\"", CancellationToken.None);
        var replaced = await _wishes.TryReplaceAsync(updated, created.ETag, CancellationToken.None);
        var missing = await _wishes.TryReplaceAsync(NewWish(listId, "Absent", null), created.ETag, CancellationToken.None);

        Assert.Null(stale.Wish);
        Assert.False(stale.NotFound);
        Assert.Equal("Livre de p\u00E2tisserie", replaced.Wish?.Wish.Name);
        Assert.NotEqual(created.ETag, replaced.Wish?.ETag);
        Assert.Null(missing.Wish);
        Assert.True(missing.NotFound);
        Assert.True(await DocumentExistsAsync(listId, "res:" + created.Wish.Id));
    }

    [Fact]
    public async Task Links_PersistOnCreateAndReplacement()
    {
        var listId = Guid.NewGuid().ToString("D");
        var created = await _wishes.CreateAsync(
            NewWish(listId, "Livre", null) with { Links = ["https://example.com/a", "https://shop.example.org/b"] },
            CancellationToken.None);
        var loaded = await _wishes.FindAsync(listId, created.Wish.Id, CancellationToken.None);
        Assert.Equal(new[] { "https://example.com/a", "https://shop.example.org/b" }, loaded?.Wish.Links);
        var replaced = await _wishes.TryReplaceAsync(
            loaded!.Wish with { Links = ["https://shop.example.org/b"] },
            loaded.ETag,
            CancellationToken.None);
        Assert.NotNull(replaced.Wish);
        var reloaded = await _wishes.FindAsync(listId, created.Wish.Id, CancellationToken.None);
        Assert.Equal(new[] { "https://shop.example.org/b" }, reloaded?.Wish.Links);
    }

    [Fact]
    public async Task Amount_PersistsAndCanBeCleared()
    {
        var listId = Guid.NewGuid().ToString("D");
        var created = await _wishes.CreateAsync(
            NewWish(listId, "Livre", null) with { Amount = new WishAmount(12340, "KWD") },
            CancellationToken.None);
        var loaded = await _wishes.FindAsync(listId, created.Wish.Id, CancellationToken.None);
        Assert.Equal(new WishAmount(12340, "KWD"), loaded?.Wish.Amount);
        var replaced = await _wishes.TryReplaceAsync(
            loaded!.Wish with { Amount = null }, loaded.ETag, CancellationToken.None);
        Assert.NotNull(replaced.Wish);
        var reloaded = await _wishes.FindAsync(listId, created.Wish.Id, CancellationToken.None);
        Assert.Null(reloaded?.Wish.Amount);
    }

    [Fact]
    public async Task DeleteWithReservation_RemovesWishAndReservationAtomically()
    {
        var listId = Guid.NewGuid().ToString("D");
        var reserved = await _wishes.CreateAsync(NewWish(listId, "Livre r\u00E9serv\u00E9", null), CancellationToken.None);
        var unreserved = await _wishes.CreateAsync(NewWish(listId, "Livre libre", null), CancellationToken.None);
        await SeedReservationAsync(listId, reserved.Wish.Id);

        Assert.True(await _wishes.DeleteWithReservationAsync(listId, reserved.Wish.Id, CancellationToken.None));
        Assert.True(await _wishes.DeleteWithReservationAsync(listId, unreserved.Wish.Id, CancellationToken.None));
        Assert.False(await _wishes.DeleteWithReservationAsync(listId, reserved.Wish.Id, CancellationToken.None));

        Assert.Null(await _wishes.FindAsync(listId, reserved.Wish.Id, CancellationToken.None));
        Assert.False(await DocumentExistsAsync(listId, "res:" + reserved.Wish.Id));
        Assert.Null(await _wishes.FindAsync(listId, unreserved.Wish.Id, CancellationToken.None));
    }

    [Fact]
    public async Task ReservationBatchFencesGrantAndWishChangesAndNeverOverwritesWinner()
    {
        using var reservations = new CosmosReservationStore(_options);
        var id = Guid.NewGuid().ToString("D");
        var now = DateTimeOffset.UtcNow;
        var list = await _lists.CreateAsync(
            new ListDocument(id, id, "list", NewOwner(), "Noel", [], "active", now, now), CancellationToken.None);
        var wish = await _wishes.CreateAsync(NewWish(id, "Livre", null), CancellationToken.None);
        var first = new ReservationDocument("res:" + wish.Wish.Id, id, "reservation",
            wish.Wish.Id, NewOwner(), "nothing", now, Guid.NewGuid().ToString("D"));
        var updatedList = await _lists.TryReplaceAsync(list.List with { Name = "Updated" }, list.ETag, CancellationToken.None);

        Assert.Equal(ReservationCreateOutcome.Changed,
            await reservations.TryCreateAsync(list, wish, first, CancellationToken.None));
        Assert.False(await DocumentExistsAsync(id, first.Id));
        list = updatedList.List!;
        var replacedWish = await _wishes.TryReplaceAsync(wish.Wish with { Name = "Updated" }, wish.ETag, CancellationToken.None);
        Assert.Equal(ReservationCreateOutcome.Changed,
            await reservations.TryCreateAsync(list, wish, first, CancellationToken.None));
        Assert.False(await DocumentExistsAsync(id, first.Id));
        wish = replacedWish.Wish!;

        Assert.Equal(ReservationCreateOutcome.Created,
            await reservations.TryCreateAsync(list, wish, first, CancellationToken.None));
        var currentList = (await _lists.FindAsync(id, CancellationToken.None))!;
        var currentWish = (await _wishes.FindAsync(id, wish.Wish.Id, CancellationToken.None))!;
        Assert.Equal(ReservationCreateOutcome.AlreadyReserved,
            await reservations.TryCreateAsync(currentList, currentWish, first with { ReserverId = NewOwner() }, CancellationToken.None));
        var container = _cosmos.GetContainer(_options.Database, "lists");
        var stored = await container.ReadItemAsync<ReservationDocument>(first.Id, new PartitionKey(id));
        Assert.Equal(first.ReserverId, stored.Resource.ReserverId);
        var listed = await reservations.ListAsync(id, CancellationToken.None);
        Assert.Equal(first, Assert.Single(listed));
        Assert.Empty(await reservations.ListAsync(Guid.NewGuid().ToString("D"), CancellationToken.None));
    }

    [Fact]
    public async Task OwnerVisibilityIsFencedAndOnlyReserverCanChangeIt()
    {
        using var reservations = new CosmosReservationStore(_options);
        var id = Guid.NewGuid().ToString("D");
        var now = DateTimeOffset.UtcNow;
        var list = await _lists.CreateAsync(
            new ListDocument(id, id, "list", NewOwner(), "Noel", [], "active", now, now), CancellationToken.None);
        var wish = await _wishes.CreateAsync(NewWish(id, "Livre", null), CancellationToken.None);
        var reservation = new ReservationDocument("res:" + wish.Wish.Id, id, "reservation",
            wish.Wish.Id, NewOwner(), "nothing", now, Guid.NewGuid().ToString("D"));
        Assert.Equal(ReservationCreateOutcome.Created,
            await reservations.TryCreateAsync(list, wish, reservation, CancellationToken.None));
        Assert.Empty(await reservations.ListVisibleForOwnerAsync(id, CancellationToken.None));
        Assert.False(await reservations.TrySetVisibilityAsync(id, wish.Wish.Id, NewOwner(), reservation.Token, "full", CancellationToken.None));
        Assert.False(await reservations.TrySetVisibilityAsync(id, wish.Wish.Id, reservation.ReserverId, "stale", "full", CancellationToken.None));
        Assert.True(await reservations.TrySetVisibilityAsync(id, wish.Wish.Id, reservation.ReserverId, reservation.Token, "full", CancellationToken.None));
        Assert.Equal("full", Assert.Single(await reservations.ListVisibleForOwnerAsync(id, CancellationToken.None)).Visibility);
        Assert.True(await reservations.TrySetVisibilityAsync(id, wish.Wish.Id, reservation.ReserverId, reservation.Token, "nothing", CancellationToken.None));
        Assert.Empty(await reservations.ListVisibleForOwnerAsync(id, CancellationToken.None));
    }

    [Fact]
    public async Task ReserverDiscoveryAndCancellationAreScopedToTheReserver()
    {
        using var reservations = new CosmosReservationStore(_options);
        var id = Guid.NewGuid().ToString("D");
        var now = DateTimeOffset.UtcNow;
        var list = await _lists.CreateAsync(
            new ListDocument(id, id, "list", NewOwner(), "Noel", [], "active", now, now), CancellationToken.None);
        var wish = await _wishes.CreateAsync(NewWish(id, "Livre", null), CancellationToken.None);
        var reserver = NewOwner();
        var other = NewOwner();
        var reservation = new ReservationDocument("res:" + wish.Wish.Id, id, "reservation",
            wish.Wish.Id, reserver, "nothing", now, Guid.NewGuid().ToString("D"));
        Assert.Equal(ReservationCreateOutcome.Created,
            await reservations.TryCreateAsync(list, wish, reservation, CancellationToken.None));
        Assert.Equal(reservation, Assert.Single(await reservations.ListForReserverAsync(reserver, CancellationToken.None)));
        Assert.Empty(await reservations.ListForReserverAsync(other, CancellationToken.None));
        Assert.False(await reservations.TryCancelAsync(id, wish.Wish.Id, other, reservation.Token, CancellationToken.None));
        Assert.False(await reservations.TryCancelAsync(id, wish.Wish.Id, reserver, "wrong", CancellationToken.None));
        Assert.True(await reservations.TryCancelAsync(id, wish.Wish.Id, reserver, reservation.Token, CancellationToken.None));
        Assert.False(await reservations.TryCancelAsync(id, wish.Wish.Id, reserver, reservation.Token, CancellationToken.None));
        Assert.Empty(await reservations.ListForReserverAsync(reserver, CancellationToken.None));
    }

    [Fact]
    public async Task AddingAReservationDoesNotChangeTheWishETagOrListDetailETag()
    {
        var listId = Guid.NewGuid().ToString("D");
        var now = new DateTimeOffset(2026, 12, 25, 23, 5, 11, 204, TimeSpan.Zero);
        var created = await _wishes.CreateAsync(NewWish(listId, "Livre", "note"), CancellationToken.None);

        var wishETagBefore = WishETag.For(created.Wish.Id, created.Wish.Name, created.Wish.Notes, created.Wish.UpdatedAt);
        var detailETagBefore = ListDetailETag.For(
            listId,
            "No\u00EBl",
            now,
            [new ListDetailWishProjection(created.Wish.Id, created.Wish.Name, created.Wish.Notes, created.Wish.UpdatedAt)]);

        await SeedReservationAsync(listId, created.Wish.Id);
        var reloaded = await _wishes.ListAsync(listId, CancellationToken.None);
        var wish = Assert.Single(reloaded).Wish;

        Assert.Equal(wishETagBefore, WishETag.For(wish.Id, wish.Name, wish.Notes, wish.UpdatedAt));
        Assert.Equal(
            detailETagBefore,
            ListDetailETag.For(
                listId,
                "No\u00EBl",
                now,
                [new ListDetailWishProjection(wish.Id, wish.Name, wish.Notes, wish.UpdatedAt)]));
    }

    private async Task SeedReservationAsync(string listId, string wishId)
    {
        var container = _cosmos.GetContainer(_options.Database, "lists");
        await container.CreateItemAsync(
            new
            {
                id = "res:" + wishId,
                listId,
                type = "reservation",
                wishId,
                reserverId = NewOwner(),
                visibility = "hidden",
                createdAt = DateTimeOffset.UtcNow,
            },
            new PartitionKey(listId));
    }

    private async Task<bool> DocumentExistsAsync(string listId, string id)
    {
        var container = _cosmos.GetContainer(_options.Database, "lists");
        try
        {
            await container.ReadItemAsync<JsonElement>(id, new PartitionKey(listId));
            return true;
        }
        catch (CosmosException exception) when (exception.StatusCode == HttpStatusCode.NotFound)
        {
            return false;
        }
    }

    private static string NewOwner() => Guid.NewGuid().ToString("N") + Guid.NewGuid().ToString("N");

    private static WishDocument NewWish(string listId, string name, string? notes)
    {
        var now = new DateTimeOffset(2026, 12, 25, 23, 5, 11, 204, TimeSpan.Zero);
        return new WishDocument(Guid.NewGuid().ToString("D"), listId, "wish", name, notes, now, now);
    }
}
