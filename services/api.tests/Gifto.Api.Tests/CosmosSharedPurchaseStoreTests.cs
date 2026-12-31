using System.Text.Json;
using Gifto.Infrastructure.Cosmos;
using Microsoft.Azure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class CosmosSharedPurchaseStoreTests : IDisposable
{
    private readonly CosmosOptions _options = new()
    {
        Endpoint = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT") ?? "http://localhost:8081/",
        Key = "ZW11bGF0b3I=",
        CreateIfMissing = true,
    };
    private readonly CosmosListStore _lists;
    private readonly CosmosWishStore _wishes;
    private readonly CosmosReservationStore _reservations;
    private readonly CosmosSharedPurchaseStore _purchases;
    private readonly CosmosClient _client;

    public CosmosSharedPurchaseStoreTests()
    {
        _lists = new CosmosListStore(_options);
        _wishes = new CosmosWishStore(_options);
        _reservations = new CosmosReservationStore(_options);
        _purchases = new CosmosSharedPurchaseStore(_options);
        _client = new CosmosClient(_options.Endpoint, _options.Key, new CosmosClientOptions
        {
            ConnectionMode = ConnectionMode.Gateway,
            LimitToEndpoint = true,
            UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
        });
    }

    public void Dispose()
    {
        _lists.Dispose();
        _wishes.Dispose();
        _reservations.Dispose();
        _purchases.Dispose();
        _client.Dispose();
    }

    [Fact]
    public async Task PurchaseCreationAndChangesAreFencedAgainstReservationAndPurchaseChanges()
    {
        var (listId, wishId, reserver, owner, token) = await SeedReservationAsync();
        var (list, wish, reservation) = await ReadStateAsync(listId, wishId);
        var purchase = Purchase(listId, wishId, reserver, owner);
        Assert.True(await _purchases.TryCreateAsync(list, wish, reservation, purchase, default));
        Assert.False(await _purchases.TryCreateAsync(list, wish, reservation, purchase, default));

        var attached = await _purchases.FindReservationAsync(listId, wishId, default);
        Assert.Equal(purchase.Id, attached?.Reservation.PurchaseId);
        var current = (await _purchases.FindAsync(listId, purchase.Id, default))!;
        var latestList = (await _lists.FindAsync(listId, default))!;
        var participant = "alex-" + listId;
        var updated = current.Purchase with { Participants = [new(participant, 200_000, "connection-version")] };
        Assert.True(await _purchases.TryReplaceAsync(latestList, attached!, current, updated, default));
        Assert.False(await _purchases.TryReplaceAsync(latestList, attached!, current, updated, default));
        Assert.Single(await _purchases.FindForUserAsync(participant, default));
        Assert.Empty(await _purchases.FindForUserAsync("unrelated-" + purchase.Id, default));

        var after = (await _purchases.FindAsync(listId, purchase.Id, default))!;
        Assert.Equal(200_000, Assert.Single(after.Purchase.Participants).AmountTenThousandths);
        Assert.Equal("connection-version", Assert.Single(after.Purchase.Participants).ConnectionVersion);
        Assert.True(await _reservations.TryCancelAsync(listId, wishId, reserver, token, default));
        Assert.False(await _purchases.TryReplaceAsync(
            (await _lists.FindAsync(listId, default))!, attached!, after,
            after.Purchase with { Participants = [] }, default));
        Assert.NotNull(await _purchases.FindAsync(listId, purchase.Id, default));
    }

    [Fact]
    public async Task CancelledReservationCannotCreatePurchaseAndSettledPurchaseCannotChange()
    {
        var (listId, wishId, reserver, owner, token) = await SeedReservationAsync();
        var (list, wish, reservation) = await ReadStateAsync(listId, wishId);
        var purchase = Purchase(listId, wishId, reserver, owner);
        Assert.True(await _reservations.TryCancelAsync(listId, wishId, reserver, token, default));
        Assert.False(await _purchases.TryCreateAsync(list, wish, reservation, purchase, default));
        Assert.Null(await _purchases.FindAsync(listId, purchase.Id, default));

        (listId, wishId, reserver, owner, _) = await SeedReservationAsync();
        (list, wish, reservation) = await ReadStateAsync(listId, wishId);
        purchase = Purchase(listId, wishId, reserver, owner);
        Assert.True(await _purchases.TryCreateAsync(list, wish, reservation, purchase, default));
        var container = _client.GetContainer(_options.Database, "lists");
        await container.ReplaceItemAsync(purchase with { Settled = true }, purchase.Id, new PartitionKey(listId));
        var settled = (await _purchases.FindAsync(listId, purchase.Id, default))!;
        Assert.False(await _purchases.TryReplaceAsync(
            (await _lists.FindAsync(listId, default))!,
            (await _purchases.FindReservationAsync(listId, wishId, default))!,
            settled, settled.Purchase with { Participants = [new("alex", 1)] }, default));
    }

    private async Task<(string ListId, string WishId, string Reserver, string Owner, string Token)> SeedReservationAsync()
    {
        var listId = Guid.NewGuid().ToString("D");
        var wishId = Guid.NewGuid().ToString("D");
        var owner = "owner-" + listId;
        var reserver = "reserver-" + listId;
        var token = Guid.NewGuid().ToString("D");
        var now = DateTimeOffset.UtcNow;
        var list = await _lists.CreateAsync(new ListDocument(listId, listId, "list", owner,
            "List", [reserver], "active", now, now), default);
        var wish = await _wishes.CreateAsync(new WishDocument(wishId, listId, "wish",
            "Wish", null, now, now), default);
        var reservation = new ReservationDocument("res:" + wishId, listId, "reservation",
            wishId, reserver, "nothing", now, token);
        Assert.Equal(ReservationCreateOutcome.Created,
            await _reservations.TryCreateAsync(list, wish, reservation, default));
        return (listId, wishId, reserver, owner, token);
    }

    private async Task<(StoredList, StoredWish, StoredPurchaseReservation)> ReadStateAsync(string listId, string wishId) =>
        ((await _lists.FindAsync(listId, default))!, (await _wishes.FindAsync(listId, wishId, default))!,
            (await _purchases.FindReservationAsync(listId, wishId, default))!);

    private static SharedPurchaseDocument Purchase(string listId, string wishId, string reserver, string owner) =>
        new("purchase:" + Guid.NewGuid().ToString("D"), listId, "sharedPurchase", wishId, reserver, owner,
            "CAD", [], false, DateTimeOffset.UtcNow);
}
