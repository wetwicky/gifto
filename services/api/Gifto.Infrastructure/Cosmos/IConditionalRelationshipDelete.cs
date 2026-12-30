namespace Gifto.Infrastructure.Cosmos;

public interface IConditionalRelationshipDelete
{
    /// <summary>Deletes the relationship only when the stored ETag matches; false on missing or changed records.</summary>
    Task<bool> TryDeleteAsync(string id, string etag, CancellationToken cancellationToken);
}
