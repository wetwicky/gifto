namespace Gifto.Infrastructure.Cosmos;

public interface IAccountGrantedListStore
{
    /// <summary>
    /// Discovers lists containing a grant or grant-version reference to a user,
    /// including hidden lists. Point-read before changing each candidate.
    /// </summary>
    Task<IReadOnlyList<ListDocument>> ListForAccountGrantCleanupAsync(
        string userId, CancellationToken cancellationToken);
}
