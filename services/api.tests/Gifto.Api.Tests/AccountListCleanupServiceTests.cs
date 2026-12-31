using Gifto.Api;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class AccountListCleanupServiceTests
{
    [Fact]
    public async Task Cleanup_RetriesInterruptedHiddenListAndIgnoresStaleCandidates()
    {
        var lists = new InMemoryListStore();
        var active = lists.Seed(List("owner", "active"));
        var hidden = lists.Seed(List("owner", "deleting"));
        var other = lists.Seed(List("other", "active"));
        var disappeared = List("owner", "active");
        var discovery = new Discovery(active, hidden, other, disappeared);
        var deletion = new FailOnceDeletion(lists);
        var service = new AccountListCleanupService(discovery, lists, deletion);

        await Assert.ThrowsAsync<InvalidOperationException>(() => service.CleanupAsync("owner", CancellationToken.None));
        Assert.Equal("deleting", lists.Document(active.Id)!.Status);

        await service.CleanupAsync("owner", CancellationToken.None);

        Assert.Null(lists.Document(active.Id));
        Assert.Null(lists.Document(hidden.Id));
        Assert.NotNull(lists.Document(other.Id));
    }

    [Fact]
    public async Task Cleanup_UnknownStatusFailsClosed()
    {
        var lists = new InMemoryListStore();
        var unknown = lists.Seed(List("owner", "archived"));
        var service = new AccountListCleanupService(
            new Discovery(unknown), lists, new ListDeletionService(lists, TimeProvider.System));

        await Assert.ThrowsAsync<InvalidOperationException>(() => service.CleanupAsync("owner", CancellationToken.None));

        Assert.NotNull(lists.Document(unknown.Id));
    }

    private static ListDocument List(string owner, string status)
    {
        var id = Guid.NewGuid().ToString("D");
        return new ListDocument(id, id, "list", owner, "Test", [], status,
            DateTimeOffset.UtcNow, DateTimeOffset.UtcNow);
    }

    private sealed class Discovery(params ListDocument[] candidates) : IAccountOwnedListStore
    {
        public Task<IReadOnlyList<ListDocument>> ListForAccountCleanupAsync(
            string ownerId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<ListDocument>>(candidates);
    }

    private sealed class FailOnceDeletion(InMemoryListStore lists) : IListDeletionService
    {
        private readonly ListDeletionService _inner = new(lists, TimeProvider.System);
        private bool _failed;

        public async Task<ListDeletionResult> DeleteAsync(
            string listId, string callerId, string? ifMatch, CancellationToken cancellationToken)
        {
            if (!_failed)
            {
                _failed = true;
                var stored = (await lists.FindAsync(listId, cancellationToken))!;
                await lists.TryReplaceAsync(stored.List with { Status = "deleting" }, stored.ETag, cancellationToken);
                throw new InvalidOperationException("Simulated interruption.");
            }

            return await _inner.DeleteAsync(listId, callerId, ifMatch, cancellationToken);
        }

        public Task CascadeAsync(string listId, CancellationToken cancellationToken) =>
            _inner.CascadeAsync(listId, cancellationToken);
    }
}
