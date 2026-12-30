using Gifto.Api;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class AccountRelationshipCleanupServiceTests
{
    [Fact]
    public async Task Cleanup_RemovesConnectionsAndInvitationsButNotOtherRelationships()
    {
        var store = new InMemoryRelationshipStore();
        var connection = Relationship("connection", "connected") with
        {
            FirstUserId = "owner",
            SecondUserId = "other",
        };
        var incoming = Relationship("incoming", "pending") with
        {
            SecondToFirst = new InvitationSlot("other", DateTimeOffset.UtcNow),
        };
        var unrelated = Relationship("unrelated", "pending") with
        {
            FirstEmail = "third@example.test",
            SecondEmail = "fourth@example.test",
        };
        await store.TryCreateAsync(connection, CancellationToken.None);
        await store.TryCreateAsync(incoming, CancellationToken.None);
        await store.TryCreateAsync(unrelated, CancellationToken.None);
        var service = new AccountRelationshipCleanupService(store, store);

        await service.CleanupAsync("owner", "owner@example.test", CancellationToken.None);
        await service.CleanupAsync("owner", "owner@example.test", CancellationToken.None);

        Assert.Equal([unrelated], store.Documents);
    }

    [Fact]
    public async Task Cleanup_RechecksAChangedRelationshipAndPreservesAnotherAccountsConnection()
    {
        var store = new InMemoryRelationshipStore();
        var initial = Relationship("race", "connected") with { FirstUserId = "owner", SecondUserId = "other" };
        await store.TryCreateAsync(initial, CancellationToken.None);
        store.BeforeDelete = () =>
        {
            var stored = store.FindAsync(initial.Id, CancellationToken.None).GetAwaiter().GetResult()!;
            var changed = initial with { FirstUserId = "replacement" };
            Assert.True(store.TryReplaceAsync(changed, stored.ETag, CancellationToken.None).GetAwaiter().GetResult());
        };
        var service = new AccountRelationshipCleanupService(store, store);

        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.CleanupAsync("owner", "owner@example.test", CancellationToken.None));

        Assert.Equal("replacement", Assert.Single(store.Documents).FirstUserId);
    }

    [Fact]
    public async Task Cleanup_RejectsAmbiguousPendingSenderAndUnknownStatus()
    {
        var store = new InMemoryRelationshipStore();
        var pending = Relationship("pending", "pending") with
        {
            FirstToSecond = new InvitationSlot("replacement", DateTimeOffset.UtcNow),
        };
        await store.TryCreateAsync(pending, CancellationToken.None);
        var service = new AccountRelationshipCleanupService(store, store);
        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.CleanupAsync("owner", "owner@example.test", CancellationToken.None));
        Assert.Single(store.Documents);

        var stored = (await store.FindAsync(pending.Id, CancellationToken.None))!;
        await store.TryReplaceAsync(pending with { Status = "unknown" }, stored.ETag, CancellationToken.None);
        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.CleanupAsync("owner", "owner@example.test", CancellationToken.None));
        Assert.Single(store.Documents);
    }

    [Fact]
    public async Task Cleanup_FindsOutgoingInvitationsWithoutAnEmailAndFailsOnRepeatedConflicts()
    {
        var store = new InMemoryRelationshipStore();
        var outgoing = Relationship("outgoing", "pending") with
        {
            FirstToSecond = new InvitationSlot("owner", DateTimeOffset.UtcNow),
        };
        await store.TryCreateAsync(outgoing, CancellationToken.None);
        var conflict = new AlwaysConflict();
        var service = new AccountRelationshipCleanupService(store, conflict);
        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.CleanupAsync("owner", null, CancellationToken.None));
        Assert.Equal(3, conflict.Attempts);
        Assert.Single(store.Documents);

        await new AccountRelationshipCleanupService(store, store).CleanupAsync("owner", null, CancellationToken.None);
        Assert.Empty(store.Documents);
    }

    private sealed class AlwaysConflict : IConditionalRelationshipDelete
    {
        public int Attempts { get; private set; }
        public Task<bool> TryDeleteAsync(string id, string etag, CancellationToken cancellationToken)
        {
            Attempts++;
            return Task.FromResult(false);
        }
    }

    private static RelationshipDocument Relationship(string id, string status) =>
        new(id, "owner@example.test", "other@example.test", status, null, null, null, null);
}
