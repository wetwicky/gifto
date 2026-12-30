namespace Gifto.Infrastructure.Cosmos;

/// <summary>
/// Both directions of a relationship live in one document. Its id and partition
/// key are derived from the sorted, verified email pair. All state transitions
/// use create-if-absent or an ETag-conditional replace.
/// </summary>
public sealed record InvitationSlot(string SenderId, DateTimeOffset CreatedAt, string? InvitationId = null);

public sealed record RelationshipDocument(
    string Id,
    string FirstEmail,
    string SecondEmail,
    string Status,
    InvitationSlot? FirstToSecond,
    InvitationSlot? SecondToFirst,
    string? FirstUserId,
    string? SecondUserId,
    string? ConnectionVersion = null);

public sealed record StoredRelationship(RelationshipDocument Relationship, string ETag);

public interface IRelationshipStore
{
    Task<StoredRelationship?> FindAsync(string id, CancellationToken cancellationToken);

    /// <summary>Returns false if a document with this id already exists.</summary>
    Task<bool> TryCreateAsync(RelationshipDocument relationship, CancellationToken cancellationToken);

    /// <summary>Returns false if the document changed or disappeared.</summary>
    Task<bool> TryReplaceAsync(RelationshipDocument relationship, string etag, CancellationToken cancellationToken);

    /// <summary>Returns candidates only; callers must project and check the incoming direction.</summary>
    Task<IReadOnlyList<RelationshipDocument>> FindPendingForEmailAsync(string email, CancellationToken cancellationToken);

    /// <summary>Candidates only: verify both the current email and bound profile id before use.</summary>
    Task<IReadOnlyList<RelationshipDocument>> FindConnectedForEmailAsync(string email, CancellationToken cancellationToken);

    /// <summary>Export candidates; callers must authorize each direction and participant.</summary>
    Task<IReadOnlyList<RelationshipDocument>> FindForExportAsync(string userId, string? verifiedEmail, CancellationToken cancellationToken);
}
