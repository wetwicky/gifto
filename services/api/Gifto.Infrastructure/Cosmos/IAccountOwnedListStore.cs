namespace Gifto.Infrastructure.Cosmos;

public interface IAccountOwnedListStore
{
    /// <summary>
    /// Discovery candidates for account cleanup, including interrupted deletions and
    /// unexpected statuses. Point-read and verify ownership before acting.
    /// </summary>
    Task<IReadOnlyList<ListDocument>> ListForAccountCleanupAsync(
        string ownerId, CancellationToken cancellationToken);
}
