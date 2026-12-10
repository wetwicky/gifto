namespace Gifto.Infrastructure.Cosmos;

public interface IUserStore
{
    /// <summary>
    /// Creates the profile with one write. <see cref="UserDocument.Id"/> must be derived from
    /// <see cref="UserDocument.AuthUid"/> (ADR 0009), so a second profile for the account is the
    /// same (id, partition key) pair. Returns false when it already exists.
    /// </summary>
    Task<bool> TryCreateAsync(UserDocument user, CancellationToken cancellationToken);
}
