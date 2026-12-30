using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class EventStoreTests
{
    [Fact]
    public async Task CreateRejectsWrongTypeOrPartitionBeforeContactingCosmos()
    {
        using var store = new CosmosEventStore(new CosmosOptions());
        var item = new EventDocument("event", "other", "giftEvent", "organizer", "exchange", null,
            ["organizer"], new DateOnly(2027, 1, 1), 0, "CAD", DateTimeOffset.UtcNow);
        await Assert.ThrowsAsync<ArgumentException>(() => store.CreateAsync(item, CancellationToken.None));
        await Assert.ThrowsAsync<ArgumentException>(() => store.CreateAsync(
            item with { ListId = item.Id, Type = "list" }, CancellationToken.None));
        Assert.False(await store.TryFenceAsync(new StoredEvent(item, "etag"), CancellationToken.None));
    }
}
