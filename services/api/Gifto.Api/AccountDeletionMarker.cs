using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

public enum AccountDeletionMarkResult
{
    Marked,
    AlreadyMarked,
    Missing,
}

/// <summary>
/// Marks a profile for resumable deletion. This does not fence writes already
/// in flight across containers and must not itself enable account deletion.
/// </summary>
public sealed class AccountDeletionMarker(IUserStore users)
{
    private const int MaxAttempts = 3;

    public async Task<AccountDeletionMarkResult> MarkAsync(string authUid, CancellationToken cancellationToken)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(authUid);
        var id = UserIds.ForAuthUid(authUid);
        for (var attempt = 0; attempt < MaxAttempts; attempt++)
        {
            var stored = await users.FindAsync(id, cancellationToken);
            if (stored is null) return AccountDeletionMarkResult.Missing;
            if (stored.User.AuthUid != authUid)
            {
                throw new InvalidOperationException("The profile identity does not match.");
            }
            if (stored.User.Status == "deleting") return AccountDeletionMarkResult.AlreadyMarked;
            if (stored.User.Status != "active")
            {
                throw new InvalidOperationException("The profile has an unsupported deletion status.");
            }
            if (await users.TryReplaceAsync(stored.User with { Status = "deleting" }, stored.ETag, cancellationToken) is not null)
            {
                return AccountDeletionMarkResult.Marked;
            }
        }

        throw new InvalidOperationException("The profile could not be marked for deletion.");
    }
}
