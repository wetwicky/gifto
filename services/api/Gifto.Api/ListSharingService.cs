using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>Bound identities, not profile emails, are used for per-list grants.</summary>
internal sealed class ListSharingService(IRelationshipStore relationships, IUserStore users, IListStore lists)
{
    public static ListAccessSnapshot Snapshot(ListDocument list) =>
        new(new UserId(list.OwnerId), list.Status == "active" ? ListStatus.Active : ListStatus.Deleting,
            list.Grants.Select(id => new UserId(id)));

    public async Task<IReadOnlyList<Connection>> ConnectionsAsync(string callerId, string email, CancellationToken ct)
    {
        var candidates = await relationships.FindConnectedForEmailAsync(email, ct);
        var result = new Dictionary<string, Connection>(StringComparer.Ordinal);
        var ambiguous = new HashSet<string>(StringComparer.Ordinal);
        foreach (var candidate in candidates)
        {
            // Query results are not authority. Validate the current document ETag,
            // including same-state reads, as invitation decisions already do.
            while (true)
            {
                ct.ThrowIfCancellationRequested();
                var stored = await relationships.FindAsync(candidate.Id, ct);
                if (stored is null)
                {
                    break;
                }

                var r = stored.Relationship;
                var target = r.Status != "connected" ? null
                    : r.FirstEmail == email && r.FirstUserId == callerId ? r.SecondUserId
                    : r.SecondEmail == email && r.SecondUserId == callerId ? r.FirstUserId : null;
                if (!await relationships.TryReplaceAsync(r, stored.ETag, ct))
                {
                    continue;
                }

                if (target is not null && target != callerId)
                {
                    var profile = await users.FindAsync(target, ct);
                    if (profile?.User.Status == "active")
                    {
                        if (!ambiguous.Contains(target) && !result.TryAdd(target, new Connection(target, profile.User.DisplayName, r.ConnectionVersion ?? "legacy")))
                        {
                            result.Remove(target);
                            ambiguous.Add(target);
                        }
                    }
                }

                break;
            }
        }

        return result.Values.OrderBy(c => c.DisplayName, StringComparer.Ordinal).ThenBy(c => c.Id, StringComparer.Ordinal).ToList();
    }

    public async Task<StoredList?> ReadableAsync(
        string listId, string callerId, IReadOnlyList<Connection> connections, CancellationToken ct)
    {
        if (!Guid.TryParse(listId, out var parsed))
        {
            return null;
        }

        var stored = await lists.FindAsync(parsed.ToString("D"), ct);
        if (stored is null || stored.List.Type != "list" ||
            ListAccessPolicy.Read(Snapshot(stored.List), new UserId(callerId),
                connections.Any(c => c.Id == stored.List.OwnerId && HasGrant(stored.List, callerId, c.Version))) != AccessDecision.Allowed)
        {
            return null;
        }

        return stored;
    }

    /// <summary>A no-op conditional list replacement fences reads against concurrent revocation/deletion.</summary>
    public async Task<bool> FenceAsync(StoredList stored, CancellationToken ct) =>
        (await lists.TryReplaceAsync(stored.List, stored.ETag, ct)).List is not null;

    public static bool HasGrant(ListDocument list, string recipientId, string version) =>
        list.Grants.Contains(recipientId) &&
        ((list.GrantVersions?.GetValueOrDefault(recipientId) ?? "legacy") == version);
}

internal sealed record Connection(string Id, string? DisplayName, string Version);
internal sealed record ConnectionCollection(IReadOnlyList<Connection> Items);
internal sealed record SharingConnection(string Id, string? DisplayName, bool Shared);
internal sealed record ListSharing(string Etag, IReadOnlyList<SharingConnection> Items);
