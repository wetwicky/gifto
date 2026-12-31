using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// Removes owned list partitions as one step of account deletion. The caller
/// must first prevent concurrent account writes and must retry failures.
/// </summary>
public sealed class AccountListCleanupService(
    IAccountOwnedListStore discovery, IListStore lists, IListDeletionService deletion)
{
    public async Task CleanupAsync(string ownerId, CancellationToken cancellationToken)
    {
        foreach (var candidate in await discovery.ListForAccountCleanupAsync(ownerId, cancellationToken))
        {
            var current = await lists.FindAsync(candidate.Id, cancellationToken);
            if (current is null || current.List.Type != "list" || current.List.OwnerId != ownerId)
            {
                continue;
            }

            if (current.List.Status is not ("active" or "deleting"))
            {
                throw new InvalidOperationException("An owned list has an unsupported deletion status.");
            }

            var result = await deletion.DeleteAsync(current.List.Id, ownerId, null, cancellationToken);
            if (result != ListDeletionResult.Deleted)
            {
                // Recheck because another cleanup may have removed it.
                current = await lists.FindAsync(candidate.Id, cancellationToken);
                if (current is not null && current.List.Type == "list" && current.List.OwnerId == ownerId)
                {
                    throw new InvalidOperationException("An owned list could not be deleted.");
                }
            }
        }
    }
}
