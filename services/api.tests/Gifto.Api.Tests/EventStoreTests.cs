using System.Text.Json;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class EventStoreTests
{
    [Fact]
    public void ExistingDocumentsWithoutRecurrenceAreOneTimeEvents()
    {
        const string json = """
            {"id":"event","listId":"event","type":"giftEvent","organizerId":"organizer",
             "kind":"exchange","beneficiaryId":null,"participantIds":["organizer"],"date":"2027-01-01",
             "targetTenThousandths":0,"currency":"CAD","createdAt":"2026-01-01T00:00:00Z"}
            """;
        var item = JsonSerializer.Deserialize<EventDocument>(json, new JsonSerializerOptions(JsonSerializerDefaults.Web));
        Assert.NotNull(item);
        Assert.False(item.Yearly);
    }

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
