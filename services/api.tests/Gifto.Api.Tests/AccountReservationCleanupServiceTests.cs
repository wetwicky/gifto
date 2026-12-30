using Gifto.Api;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

public sealed class AccountReservationCleanupServiceTests
{
    [Fact]
    public async Task Cleanup_ReleasesMineAndRetriesAChangedReservationWithoutTouchingOthers()
    {
        var mine = Reservation("owner", "old-token");
        var other = Reservation("other", "other-token");
        var store = new Store(mine, other) { ChangeOnce = true };
        var service = new AccountReservationCleanupService(store);

        await service.CleanupAsync("owner", CancellationToken.None);

        Assert.Equal([other], store.Items);
        Assert.Equal(["old-token", "new-token"], store.Attempts.Select(item => item.Token));
    }

    [Fact]
    public async Task Cleanup_FailsRatherThanClaimingSuccessIfCancellationKeepsLosing()
    {
        var mine = Reservation("owner", "token");
        var store = new Store(mine) { AlwaysFail = true };
        var service = new AccountReservationCleanupService(store);

        await Assert.ThrowsAsync<InvalidOperationException>(() => service.CleanupAsync("owner", CancellationToken.None));

        Assert.Equal(3, store.Attempts.Count);
        Assert.Equal([mine], store.Items);
    }

    private static ReservationDocument Reservation(string userId, string token)
    {
        var wishId = Guid.NewGuid().ToString("D");
        return new ReservationDocument("res:" + wishId, Guid.NewGuid().ToString("D"),
            "reservation", wishId, userId, "nothing", DateTimeOffset.UtcNow, token);
    }

    private sealed class Store(params ReservationDocument[] initial) : IReservationStore
    {
        public List<ReservationDocument> Items { get; } = [.. initial];
        public List<ReservationDocument> Attempts { get; } = [];
        public bool ChangeOnce { get; set; }
        public bool AlwaysFail { get; set; }

        public Task<IReadOnlyList<ReservationDocument>> ListForReserverAsync(
            string reserverId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<ReservationDocument>>([.. Items]);

        public Task<bool> TryCancelAsync(string listId, string wishId, string reserverId, string token, CancellationToken cancellationToken)
        {
            var item = Items.Single(r => r.ListId == listId && r.WishId == wishId && r.ReserverId == reserverId);
            Attempts.Add(item);
            if (ChangeOnce)
            {
                ChangeOnce = false;
                Items[Items.IndexOf(item)] = item with { Token = "new-token" };
                return Task.FromResult(false);
            }
            if (AlwaysFail || item.Token != token) return Task.FromResult(false);
            Items.Remove(item);
            return Task.FromResult(true);
        }

        public Task<IReadOnlyList<ReservationDocument>> ListAsync(string listId, CancellationToken cancellationToken) =>
            throw new NotSupportedException();
        public Task<IReadOnlyList<ReservationDocument>> ListVisibleForOwnerAsync(string listId, CancellationToken cancellationToken) =>
            throw new NotSupportedException();
        public Task<bool> TrySetVisibilityAsync(string listId, string wishId, string reserverId, string token, string visibility, CancellationToken cancellationToken) =>
            throw new NotSupportedException();
        public Task<ReservationCreateOutcome> TryCreateAsync(StoredList list, StoredWish wish, ReservationDocument reservation, CancellationToken cancellationToken) =>
            throw new NotSupportedException();
    }
}
