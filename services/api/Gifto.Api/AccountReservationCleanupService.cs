using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// Releases a person's reservations as one step of account deletion. The
/// caller must first prevent concurrent account writes and must retry failures.
/// </summary>
public sealed class AccountReservationCleanupService(IReservationStore reservations)
{
    private const int MaxPasses = 3;

    public async Task CleanupAsync(string userId, CancellationToken cancellationToken)
    {
        for (var pass = 0; pass < MaxPasses; pass++)
        {
            var candidates = await reservations.ListForReserverAsync(userId, cancellationToken);
            var mine = candidates.Where(candidate =>
                candidate.Type == "reservation" && candidate.ReserverId == userId).ToArray();
            if (mine.Length == 0)
            {
                return;
            }

            foreach (var reservation in mine)
            {
                await reservations.TryCancelAsync(
                    reservation.ListId, reservation.WishId, userId, reservation.Token, cancellationToken);
            }
        }

        var remaining = await reservations.ListForReserverAsync(userId, cancellationToken);
        if (remaining.Any(candidate => candidate.Type == "reservation" && candidate.ReserverId == userId))
        {
            throw new InvalidOperationException("Some reservations could not be released.");
        }
    }
}
