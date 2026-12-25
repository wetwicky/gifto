namespace Gifto.Infrastructure.Cosmos;

/// <summary>A profile as stored, with the ETag of that version (quoted, as Cosmos DB returns it).</summary>
public sealed record StoredUser(UserDocument User, string ETag);

public interface IUserStore
{
    /// <summary>
    /// Creates the profile with one write. <see cref="UserDocument.Id"/> must be derived from
    /// <see cref="UserDocument.AuthUid"/> (ADR 0009), so a second profile for the account is the
    /// same (id, partition key) pair. Returns false when it already exists.
    /// </summary>
    Task<bool> TryCreateAsync(UserDocument user, CancellationToken cancellationToken);

    /// <summary>Point read by profile id (partition key /id). Null when there is no such profile.</summary>
    Task<StoredUser?> FindAsync(string id, CancellationToken cancellationToken);

    /// <summary>Replaces the profile only if its ETag is still <paramref name="ifMatchETag"/>. Null on 412.</summary>
    Task<StoredUser?> TryReplaceAsync(UserDocument user, string ifMatchETag, CancellationToken cancellationToken);
}
