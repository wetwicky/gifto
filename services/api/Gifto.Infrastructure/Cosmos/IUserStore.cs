namespace Gifto.Infrastructure.Cosmos;

public interface IUserStore
{
    /// <summary>
    /// Creates the profile unless one already exists for <see cref="UserDocument.AuthUid"/>.
    /// Returns false when it already exists.
    /// </summary>
    Task<bool> TryCreateAsync(UserDocument user, CancellationToken cancellationToken);
}
