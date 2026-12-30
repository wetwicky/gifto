using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// Removes relationship records associated with an account. Before calling,
/// all writes involving that account must be fenced, including invitations
/// from other accounts. This is not a complete account-deletion workflow.
/// </summary>
public sealed class AccountRelationshipCleanupService(
    IRelationshipStore relationships, IConditionalRelationshipDelete deletion)
{
    private const int MaxAttempts = 3;

    public async Task CleanupAsync(string userId, string? verifiedEmail, CancellationToken cancellationToken)
    {
        var candidates = await relationships.FindForExportAsync(userId, verifiedEmail, cancellationToken);
        foreach (var candidate in candidates)
        {
            var completed = false;
            for (var attempt = 0; attempt < MaxAttempts; attempt++)
            {
                var stored = await relationships.FindAsync(candidate.Id, cancellationToken);
                if (stored is null || !BelongsToAccount(stored.Relationship, userId, verifiedEmail))
                {
                    completed = true;
                    break;
                }
                if (await deletion.TryDeleteAsync(stored.Relationship.Id, stored.ETag, cancellationToken))
                {
                    completed = true;
                    break;
                }
            }
            if (!completed)
            {
                throw new InvalidOperationException("A relationship could not be removed.");
            }
        }
    }

    private static bool BelongsToAccount(RelationshipDocument relationship, string userId, string? email)
    {
        var firstEmail = email is not null && relationship.FirstEmail == email;
        var secondEmail = email is not null && relationship.SecondEmail == email;
        var bound = relationship.FirstUserId == userId || relationship.SecondUserId == userId;
        var sent = relationship.FirstToSecond?.SenderId == userId || relationship.SecondToFirst?.SenderId == userId;
        if (!firstEmail && !secondEmail && !bound && !sent) return false;

        if (relationship.Status == "connected")
        {
            if (!bound || sent ||
                (firstEmail && relationship.FirstUserId != userId) ||
                (secondEmail && relationship.SecondUserId != userId))
            {
                throw new InvalidOperationException("A connection has a conflicting account identity.");
            }
            return true;
        }

        if (relationship.Status == "pending")
        {
            if (relationship.FirstUserId is not null || relationship.SecondUserId is not null ||
                (firstEmail && relationship.FirstToSecond is { } first && first.SenderId != userId) ||
                (secondEmail && relationship.SecondToFirst is { } second && second.SenderId != userId))
            {
                throw new InvalidOperationException("An invitation has a conflicting account identity.");
            }
            return true;
        }

        throw new InvalidOperationException("A relationship has an unsupported deletion status.");
    }
}
