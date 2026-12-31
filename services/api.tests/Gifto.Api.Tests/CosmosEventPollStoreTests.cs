using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class CosmosEventPollStoreTests
{
    [Fact]
    public async Task FinalizationReplacesPollWithEventAndRejectsStaleWrites()
    {
        var options = new CosmosOptions
        {
            Endpoint = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT") ?? "http://localhost:8081/",
            Key = "ZW11bGF0b3I=",
            CreateIfMissing = true,
        };
        using var polls = new CosmosEventPollStore(options);
        using var events = new CosmosEventStore(options);
        var id = Guid.NewGuid().ToString("D");
        var date = new DateOnly(2027, 12, 7);
        var poll = new EventPollDocument(id, id, "eventPoll", "owner", ["owner", "guest"],
            new Dictionary<string, string> { ["guest"] = "generation" }, [date],
            new Dictionary<string, IReadOnlyList<DateOnly>> { ["guest"] = [date] },
            300000, "CAD", DateTimeOffset.UtcNow);
        var created = await polls.CreateAsync(poll, default);
        Assert.Contains(id, await polls.FindIdsByParticipantAsync("guest", default));
        Assert.Null(await events.FindAsync(id, default));
        Assert.True(await polls.TryReplaceAsync(created, poll, default));
        var current = await polls.FindAsync(id, default);
        Assert.NotNull(current);
        var finalized = new EventDocument(id, id, "giftEvent", "owner", "exchange", null,
            poll.ParticipantIds, date, poll.TargetTenThousandths, poll.Currency, poll.CreatedAt,
            poll.ParticipantVersions, PollHistory: new EventPollHistory(poll.Options, poll.Votes));
        Assert.False(await polls.TryFinalizeAsync(created, finalized, default));
        Assert.True(await polls.TryFinalizeAsync(current, finalized, default));
        Assert.False(await polls.TryReplaceAsync(current, poll, default));
        Assert.Null(await polls.FindAsync(id, default));
        var loaded = await events.FindAsync(id, default);
        Assert.NotNull(loaded);
        Assert.Equal(date, loaded.Event.Date);
        Assert.Equal(date, Assert.Single(loaded.Event.PollHistory!.Votes["guest"]));
        Assert.Contains(id, await events.FindIdsByParticipantAsync("guest", default));
    }
}
