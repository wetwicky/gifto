using Gifto.Api;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class AccountDeletionMarkerTests
{
    [Fact]
    public async Task Mark_RetriesConflictsAndIsIdempotent()
    {
        const string uid = "firebase-uid";
        var user = Profile(uid);
        var store = new InMemoryUserStore();
        store.Seed(user);
        store.BeforeReplace = () => store.Touch(user.Id);
        var marker = new AccountDeletionMarker(store);

        Assert.Equal(AccountDeletionMarkResult.Marked, await marker.MarkAsync(uid, CancellationToken.None));
        Assert.Equal(user with { Status = "deleting" }, store.Document(user.Id));
        Assert.Equal(AccountDeletionMarkResult.AlreadyMarked, await marker.MarkAsync(uid, CancellationToken.None));
    }

    [Fact]
    public async Task Mark_MissingOrUnexpectedProfilesNeverChangeAnotherIdentity()
    {
        const string uid = "firebase-uid";
        var user = Profile(uid);
        var store = new InMemoryUserStore();
        var marker = new AccountDeletionMarker(store);
        Assert.Equal(AccountDeletionMarkResult.Missing, await marker.MarkAsync(uid, CancellationToken.None));

        store.Seed(user with { AuthUid = "someone-else" });
        await Assert.ThrowsAsync<InvalidOperationException>(() => marker.MarkAsync(uid, CancellationToken.None));
        Assert.Equal("active", store.Document(user.Id)!.Status);

        store.Seed(user with { Status = "unknown" });
        await Assert.ThrowsAsync<InvalidOperationException>(() => marker.MarkAsync(uid, CancellationToken.None));
        Assert.Equal("unknown", store.Document(user.Id)!.Status);
    }

    private static UserDocument Profile(string uid) => new(
        UserIds.ForAuthUid(uid), uid, "person@example.test", "Person",
        DateTimeOffset.UtcNow, "terms", "privacy", DateTimeOffset.UtcNow, "active");
}
