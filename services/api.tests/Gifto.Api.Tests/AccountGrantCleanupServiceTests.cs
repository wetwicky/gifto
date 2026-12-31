using Gifto.Api;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class AccountGrantCleanupServiceTests
{
    [Fact]
    public async Task Cleanup_RemovesOnlyTheAccountReferencesAndRetriesStaleWrites()
    {
        var lists = new InMemoryListStore();
        var shared = lists.Seed(List("active") with
        {
            Grants = ["user", "other"],
            GrantVersions = new Dictionary<string, string> { ["user"] = "v1", ["other"] = "v2" },
        });
        var hidden = lists.Seed(List("deleting") with
        {
            GrantVersions = new Dictionary<string, string> { ["user"] = "orphan" },
        });
        var unrelated = lists.Seed(List("active") with { Grants = ["other"] });
        lists.BeforeReplace = () => lists.Touch(shared.Id);
        var service = new AccountGrantCleanupService(
            new Discovery(shared, hidden, unrelated, List("active")), lists, TimeProvider.System);

        await service.CleanupAsync("user", CancellationToken.None);
        await service.CleanupAsync("user", CancellationToken.None);

        var updated = lists.Document(shared.Id)!;
        Assert.Equal(["other"], updated.Grants);
        Assert.Equal(new Dictionary<string, string> { ["other"] = "v2" }, updated.GrantVersions);
        Assert.True(updated.UpdatedAt > shared.UpdatedAt);
        Assert.Empty(lists.Document(hidden.Id)!.GrantVersions!);
        Assert.Equal(unrelated, lists.Document(unrelated.Id));
    }

    [Fact]
    public async Task Cleanup_FailsClosedAfterRepeatedConflicts()
    {
        var lists = new InMemoryListStore();
        var shared = lists.Seed(List("active") with { Grants = ["user"] });
        Action? touch = null;
        touch = () => { lists.Touch(shared.Id); lists.BeforeReplace = touch; };
        lists.BeforeReplace = touch;
        var service = new AccountGrantCleanupService(new Discovery(shared), lists, TimeProvider.System);

        await Assert.ThrowsAsync<InvalidOperationException>(() => service.CleanupAsync("user", CancellationToken.None));

        Assert.Equal(["user"], lists.Document(shared.Id)!.Grants);
    }

    private static ListDocument List(string status)
    {
        var id = Guid.NewGuid().ToString("D");
        return new ListDocument(id, id, "list", "other-owner", "Test", [], status,
            DateTimeOffset.UtcNow, DateTimeOffset.UtcNow);
    }

    private sealed class Discovery(params ListDocument[] candidates) : IAccountGrantedListStore
    {
        public Task<IReadOnlyList<ListDocument>> ListForAccountGrantCleanupAsync(
            string userId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<ListDocument>>(candidates);
    }
}
