using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class CosmosEventStoreTests : IDisposable
{
    private readonly CosmosEventStore _store = new(new CosmosOptions
    {
        Endpoint = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT") ?? "http://localhost:8081/",
        Key = "ZW11bGF0b3I=",
        CreateIfMissing = true,
    });

    public void Dispose() => _store.Dispose();

    [Fact]
    public async Task EventsRoundTripAndDiscoveryOnlyReturnsParticipants()
    {
        var id = Guid.NewGuid().ToString("D");
        var organizer = Guid.NewGuid().ToString("D");
        var guest = Guid.NewGuid().ToString("D");
        var item = new EventDocument(id, id, "giftEvent", organizer, "birthday", guest,
            [organizer, guest], new DateOnly(2027, 3, 15), 300000, "CAD", DateTimeOffset.UtcNow,
            new Dictionary<string, string> { [guest] = "connection-generation" }, true);

        var created = await _store.CreateAsync(item, CancellationToken.None);
        var loaded = await _store.FindAsync(id, CancellationToken.None);
        Assert.NotNull(loaded);
        Assert.Equal(created.ETag, loaded.ETag);
        Assert.Equal(item.Date, loaded.Event.Date);
        Assert.True(loaded.Event.Yearly);
        Assert.Equal(item.Currency, loaded.Event.Currency);
        Assert.Equal(item.TargetTenThousandths, loaded.Event.TargetTenThousandths);
        Assert.Equal(item.ParticipantIds, loaded.Event.ParticipantIds);
        Assert.Equal("connection-generation", loaded.Event.ParticipantVersions![guest]);
        Assert.Contains(id, await _store.FindIdsByParticipantAsync(organizer, CancellationToken.None));
        Assert.Contains(id, await _store.FindIdsByParticipantAsync(guest, CancellationToken.None));
        Assert.DoesNotContain(id, await _store.FindIdsByParticipantAsync(Guid.NewGuid().ToString("D"), CancellationToken.None));
        Assert.Null(await _store.FindAsync(Guid.NewGuid().ToString("D"), CancellationToken.None));
    }

    [Fact]
    public async Task FenceRejectsAStaleVersion()
    {
        var id = Guid.NewGuid().ToString("D");
        var item = new EventDocument(id, id, "giftEvent", "organizer", "exchange", null,
            ["organizer"], new DateOnly(2027, 1, 1), 0, "CAD", DateTimeOffset.UtcNow);
        var created = await _store.CreateAsync(item, CancellationToken.None);

        Assert.True(await _store.TryFenceAsync(created, CancellationToken.None));
        Assert.False(await _store.TryFenceAsync(created, CancellationToken.None));
    }

    [Fact]
    public async Task DrawCanBeWrittenOnlyOnceAgainstTheOriginalVersion()
    {
        var id = Guid.NewGuid().ToString("D");
        var item = new EventDocument(id, id, "giftEvent", "organizer", "exchange", null,
            ["organizer", "guest"], new DateOnly(2027, 1, 1), 0, "CAD", DateTimeOffset.UtcNow);
        var created = await _store.CreateAsync(item, CancellationToken.None);
        var assignments = new Dictionary<string, string> { ["organizer"] = "guest", ["guest"] = "organizer" };
        Assert.True(await _store.TryAssignDrawAsync(created, "2027-01-01", assignments, CancellationToken.None));
        Assert.False(await _store.TryAssignDrawAsync(created, "2027-01-01", assignments, CancellationToken.None));
        var loaded = await _store.FindAsync(id, CancellationToken.None);
        Assert.NotNull(loaded);
        Assert.Equal("guest", loaded.Event.Draws!["2027-01-01"]["organizer"]);
        Assert.False(await _store.TryAssignDrawAsync(loaded, "2027-01-01", assignments, CancellationToken.None));
    }
}
