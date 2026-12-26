using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

public enum ListDeletionResult
{
    Deleted,
    NotFound,
    PreconditionFailed,
}

public interface IListDeletionService
{
    /// <summary>Owner-only hide-first cascade (ADR 0006). <paramref name="ifMatch"/> is the optional If-Match header, or null.</summary>
    Task<ListDeletionResult> DeleteAsync(string listId, string callerId, string? ifMatch, CancellationToken cancellationToken);

    /// <summary>Finishes a list already hidden (resume, housekeeping, account deletion).</summary>
    Task CascadeAsync(string listId, CancellationToken cancellationToken);
}

/// <summary>
/// US-GFT-38 / ADR 0006: hides a list first (<c>status = "deleting"</c>, <c>deletingSince = now</c>),
/// then hard-deletes all child documents in the <c>/listId</c> partition and finally the list document.
/// </summary>
public sealed class ListDeletionService(IListStore lists, TimeProvider time) : IListDeletionService
{
    private const int MaxHideAttempts = 3;
    private static readonly TimeSpan CascadeTimeout = TimeSpan.FromSeconds(30);

    public async Task<ListDeletionResult> DeleteAsync(
        string listId,
        string callerId,
        string? ifMatch,
        CancellationToken cancellationToken)
    {
        if (!Guid.TryParse(listId, out var parsed))
        {
            return ListDeletionResult.NotFound;
        }

        var id = parsed.ToString("D");

        for (var attempt = 1; attempt <= MaxHideAttempts; attempt++)
        {
            var stored = await lists.FindAsync(id, cancellationToken);
            if (stored is null
                || stored.List.Type != "list"
                || stored.List.OwnerId != callerId)
            {
                return ListDeletionResult.NotFound;
            }

            if (stored.List.Status == "deleting")
            {
                await CascadeBoundedAsync(id);
                return ListDeletionResult.Deleted;
            }

            if (stored.List.Status != "active")
            {
                return ListDeletionResult.NotFound;
            }

            if (!string.IsNullOrWhiteSpace(ifMatch))
            {
                var expected = ListETag.For(stored.List.Id, stored.List.Name, stored.List.UpdatedAt);
                if (!string.Equals(ifMatch.Trim(), expected, StringComparison.Ordinal))
                {
                    return ListDeletionResult.PreconditionFailed;
                }
            }

            var hidden = stored.List with
            {
                Status = "deleting",
                DeletingSince = time.GetUtcNow(),
            };
            var outcome = await lists.TryReplaceAsync(hidden, stored.ETag, cancellationToken);
            if (outcome.NotFound)
            {
                return ListDeletionResult.NotFound;
            }

            if (outcome.List is null)
            {
                continue;
            }

            await CascadeBoundedAsync(id);
            return ListDeletionResult.Deleted;
        }

        throw new InvalidOperationException($"Failed to hide list {id} after {MaxHideAttempts} attempts.");
    }

    public async Task CascadeAsync(string listId, CancellationToken cancellationToken)
    {
        var childIds = await lists.ListChildIdsAsync(listId, cancellationToken);
        if (childIds.Count > 0)
        {
            await lists.DeleteManyAsync(listId, childIds, cancellationToken);
        }

        await lists.DeleteIfExistsAsync(listId, listId, cancellationToken);
    }

    private async Task CascadeBoundedAsync(string listId)
    {
        using var timeout = new CancellationTokenSource(CascadeTimeout);
        await CascadeAsync(listId, timeout.Token);
    }
}
