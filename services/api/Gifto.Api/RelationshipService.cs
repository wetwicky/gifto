using System.Security.Cryptography;
using System.Text;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal enum InvitationOutcome
{
    Created,
    AlreadyPending,
    AlreadyConnected,
    IdentityMismatch,
}

/// <summary>
/// Single-document optimistic transitions.
/// </summary>
internal sealed class RelationshipService(IRelationshipStore store, TimeProvider time)
{
    public async Task<InvitationOutcome> InviteAsync(
        string senderId, string senderEmail, string recipientEmail, CancellationToken cancellationToken)
    {
        var (id, first, second) = Pair(senderEmail, recipientEmail);
        var senderIsFirst = senderEmail == first;
        while (true)
        {
            cancellationToken.ThrowIfCancellationRequested();
            var stored = await store.FindAsync(id, cancellationToken);
            if (stored is null)
            {
                var slot = new InvitationSlot(senderId, time.GetUtcNow(), Guid.NewGuid().ToString("N"));
                var document = new RelationshipDocument(
                    id, first, second, "pending",
                    senderIsFirst ? slot : null,
                    senderIsFirst ? null : slot,
                    null, null);
                if (await store.TryCreateAsync(document, cancellationToken))
                {
                    return InvitationOutcome.Created;
                }

                continue;
            }

            var relationship = stored.Relationship;
            if (relationship.FirstEmail != first || relationship.SecondEmail != second)
            {
                return InvitationOutcome.IdentityMismatch;
            }

            if (relationship.Status == "connected")
            {
                var knownSender = senderIsFirst ? relationship.FirstUserId : relationship.SecondUserId;
                if (knownSender != senderId)
                {
                    return InvitationOutcome.IdentityMismatch;
                }

                // A point read can be stale across Cosmos clients. Validate its
                // ETag before returning a result that depends on the state.
                if (await store.TryReplaceAsync(relationship, stored.ETag, cancellationToken))
                {
                    return InvitationOutcome.AlreadyConnected;
                }

                continue;
            }

            if (relationship.Status != "pending")
            {
                return InvitationOutcome.IdentityMismatch;
            }

            var existing = senderIsFirst ? relationship.FirstToSecond : relationship.SecondToFirst;
            if (existing is not null)
            {
                if (existing.SenderId != senderId)
                {
                    return InvitationOutcome.IdentityMismatch;
                }

                if (await store.TryReplaceAsync(relationship, stored.ETag, cancellationToken))
                {
                    return InvitationOutcome.AlreadyPending;
                }

                continue;
            }

            var opposite = senderIsFirst ? relationship.SecondToFirst : relationship.FirstToSecond;
            if (opposite?.SenderId == senderId)
            {
                return InvitationOutcome.IdentityMismatch;
            }

            var pending = new InvitationSlot(senderId, time.GetUtcNow(), Guid.NewGuid().ToString("N"));
            var updated = senderIsFirst
                ? relationship with { FirstToSecond = pending }
                : relationship with { SecondToFirst = pending };
            if (await store.TryReplaceAsync(updated, stored.ETag, cancellationToken))
            {
                return InvitationOutcome.Created;
            }
        }
    }

    public async Task<IReadOnlyList<PendingInboundInvitation>> InboundAsync(string verifiedEmail, CancellationToken cancellationToken)
    {
        var candidates = await store.FindPendingForEmailAsync(verifiedEmail, cancellationToken);
        var result = new List<PendingInboundInvitation>();
        foreach (var relationship in candidates)
        {
            if (relationship.Status != "pending")
            {
                continue;
            }

            if (relationship.FirstEmail == verifiedEmail && relationship.SecondToFirst is { } fromSecond)
            {
                result.Add(new PendingInboundInvitation(relationship.SecondEmail, fromSecond.SenderId, fromSecond.CreatedAt, SlotId(relationship.Id, fromSecond)));
            }
            else if (relationship.SecondEmail == verifiedEmail && relationship.FirstToSecond is { } fromFirst)
            {
                result.Add(new PendingInboundInvitation(relationship.FirstEmail, fromFirst.SenderId, fromFirst.CreatedAt, SlotId(relationship.Id, fromFirst)));
            }
        }

        return result.OrderBy(item => item.CreatedAt).ThenBy(item => item.FromEmail, StringComparer.Ordinal).ToList();
    }

    // Older invitations have no random id. Their immutable sender and creation
    // time provide a stable token; new invitations always receive a random id.
    private static string SlotId(string relationshipId, InvitationSlot slot) =>
        slot.InvitationId ?? Convert.ToHexStringLower(SHA256.HashData(
            Encoding.UTF8.GetBytes($"{relationshipId}:{slot.SenderId}:{slot.CreatedAt.UtcTicks}")));

    public async Task<bool> DecideAsync(
        string recipientId, string recipientEmail, string senderEmail, string invitationId,
        bool accept, IUserStore users, CancellationToken cancellationToken)
    {
        var (id, first, second) = Pair(recipientEmail, senderEmail);
        var recipientIsFirst = recipientEmail == first;
        while (true)
        {
            cancellationToken.ThrowIfCancellationRequested();
            var stored = await store.FindAsync(id, cancellationToken);
            if (stored is null)
            {
                return false;
            }

            var relationship = stored.Relationship;
            var incoming = recipientIsFirst ? relationship.SecondToFirst : relationship.FirstToSecond;
            var outgoing = recipientIsFirst ? relationship.FirstToSecond : relationship.SecondToFirst;
            var eligible = relationship.Status == "pending" &&
                relationship.FirstEmail == first && relationship.SecondEmail == second &&
                incoming is not null && SlotId(id, incoming) == invitationId &&
                incoming.SenderId != recipientId &&
                (outgoing is null || outgoing.SenderId == recipientId);
            if (!eligible)
            {
                // Validate negative decisions as well as writes against stale reads.
                if (await store.TryReplaceAsync(relationship, stored.ETag, cancellationToken))
                {
                    return false;
                }

                continue;
            }

            // This is a point-in-time check, not an atomic cross-container check.
            var sender = await users.FindAsync(incoming!.SenderId, cancellationToken);
            if (sender?.User.Status != "active")
            {
                if (await store.TryReplaceAsync(relationship, stored.ETag, cancellationToken))
                {
                    return false;
                }

                continue;
            }

            var updated = accept
                ? relationship with
                {
                    Status = "connected",
                    FirstUserId = recipientIsFirst ? recipientId : incoming.SenderId,
                    SecondUserId = recipientIsFirst ? incoming.SenderId : recipientId,
                    FirstToSecond = null,
                    SecondToFirst = null,
                }
                : recipientIsFirst
                    ? relationship with { SecondToFirst = null }
                    : relationship with { FirstToSecond = null };
            if (await store.TryReplaceAsync(updated, stored.ETag, cancellationToken))
            {
                return true;
            }
        }
    }

    /// <summary>
    /// Foundation for #11: transition the same record as invitation creation.
    /// The caller must pass the authenticated recipient's currently verified
    /// email and user id. Never expose this without the acceptance authorization.
    /// </summary>
    public async Task<bool> AcceptAsync(
        string recipientId, string recipientEmail, string senderEmail, CancellationToken cancellationToken)
    {
        var (id, first, second) = Pair(recipientEmail, senderEmail);
        var recipientIsFirst = recipientEmail == first;
        while (true)
        {
            cancellationToken.ThrowIfCancellationRequested();
            var stored = await store.FindAsync(id, cancellationToken);
            if (stored is null || stored.Relationship.Status != "pending")
            {
                return false;
            }

            var relationship = stored.Relationship;
            if (relationship.FirstEmail != first || relationship.SecondEmail != second)
            {
                return false;
            }

            var incoming = recipientIsFirst ? relationship.SecondToFirst : relationship.FirstToSecond;
            var outgoing = recipientIsFirst ? relationship.FirstToSecond : relationship.SecondToFirst;
            if (incoming is null || incoming.SenderId == recipientId ||
                (outgoing is not null && outgoing.SenderId != recipientId))
            {
                return false;
            }

            var connected = relationship with
            {
                Status = "connected",
                FirstUserId = recipientIsFirst ? recipientId : incoming.SenderId,
                SecondUserId = recipientIsFirst ? incoming.SenderId : recipientId,
                FirstToSecond = null,
                SecondToFirst = null,
            };
            if (await store.TryReplaceAsync(connected, stored.ETag, cancellationToken))
            {
                return true;
            }
        }
    }

    private static (string Id, string First, string Second) Pair(string left, string right)
    {
        var first = string.CompareOrdinal(left, right) < 0 ? left : right;
        var second = first == left ? right : left;
        // Length-prefixing makes the pair encoding unambiguous.
        var bytes = Encoding.UTF8.GetBytes($"{first.Length}:{first}{second.Length}:{second}");
        return (Convert.ToHexStringLower(SHA256.HashData(bytes)), first, second);
    }
}

internal sealed record PendingInboundInvitation(string FromEmail, string SenderId, DateTimeOffset CreatedAt, string InvitationId);
