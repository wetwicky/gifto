using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// Removes a person's list grant references. Before calling, writes involving
/// that account, including shares from other accounts, must be fenced.
/// </summary>
public sealed class AccountGrantCleanupService(
    IAccountGrantedListStore discovery, IListStore lists, TimeProvider time)
{
    private const int MaxAttempts = 3;

    public async Task CleanupAsync(string userId, CancellationToken cancellationToken)
    {
        foreach (var candidate in await discovery.ListForAccountGrantCleanupAsync(userId, cancellationToken))
        {
            var completed = false;
            for (var attempt = 0; attempt < MaxAttempts; attempt++)
            {
                var stored = await lists.FindAsync(candidate.Id, cancellationToken);
                if (stored is null || stored.List.Type != "list")
                {
                    completed = true;
                    break;
                }

                var grants = stored.List.Grants.ToHashSet(StringComparer.Ordinal);
                var versions = stored.List.GrantVersions?.ToDictionary(kv => kv.Key, kv => kv.Value, StringComparer.Ordinal);
                var changed = grants.Remove(userId);
                if (versions is not null) changed |= versions.Remove(userId);
                if (!changed)
                {
                    completed = true;
                    break;
                }

                var now = time.GetUtcNow();
                var updated = stored.List with
                {
                    Grants = grants.Order(StringComparer.Ordinal).ToList(),
                    GrantVersions = versions,
                    UpdatedAt = now > stored.List.UpdatedAt ? now : stored.List.UpdatedAt.AddTicks(1),
                };
                var result = await lists.TryReplaceAsync(updated, stored.ETag, cancellationToken);
                if (result.List is not null || result.NotFound)
                {
                    completed = true;
                    break;
                }
            }
            if (!completed)
            {
                throw new InvalidOperationException("A list grant could not be removed.");
            }
        }
    }
}
