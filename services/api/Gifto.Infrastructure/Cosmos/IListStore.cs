using System.Text.Json.Serialization;

namespace Gifto.Infrastructure.Cosmos;

/// <summary>
/// A <c>list</c> document of the <c>lists</c> container (architecture §8,
/// ADR 0006). <see cref="Id"/> equals
/// <see cref="ListId"/>, the partition key.
/// </summary>
public sealed record ListDocument(
    string Id,
    string ListId,
    string Type,
    string OwnerId,
    string Name,
    IReadOnlyList<string> Grants,
    string Status,
    DateTimeOffset CreatedAt,
    DateTimeOffset UpdatedAt,
    [property: JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
    DateTimeOffset? DeletingSince = null,
    [property: JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)]
    IReadOnlyDictionary<string, string>? GrantVersions = null);

/// <summary>A list as stored, with the Cosmos <c>_etag</c> of that version (quoted).</summary>
public sealed record StoredList(ListDocument List, string ETag);

/// <summary>The result of a conditional replace: the new version, or why it did not happen.</summary>
public sealed record ListReplaceOutcome(StoredList? List, bool NotFound);

public interface IListStore
{
    /// <summary>The active <c>list</c> documents owned by <paramref name="ownerId"/>, in no particular order.</summary>
    Task<IReadOnlyList<StoredList>> ListActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken);

    /// <summary>Discovery candidates only; point-read and authorize before returning any list.</summary>
    Task<IReadOnlyList<StoredList>> ListActiveGrantedToAsync(string viewerId, CancellationToken cancellationToken);

    /// <summary>How many active <c>list</c> documents <paramref name="ownerId"/> owns.</summary>
    Task<int> CountActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken);

    /// <summary>Point read of id = listId in partition listId. Null when missing. Any type or status.</summary>
    Task<StoredList?> FindAsync(string listId, CancellationToken cancellationToken);

    Task<StoredList> CreateAsync(ListDocument list, CancellationToken cancellationToken);

    /// <summary>Replaces the list only if its <c>_etag</c> is still <paramref name="ifMatchETag"/>.</summary>
    Task<ListReplaceOutcome> TryReplaceAsync(ListDocument list, string ifMatchETag, CancellationToken cancellationToken);

    /// <summary>Ids of every document of the partition except the list document itself.</summary>
    Task<IReadOnlyList<string>> ListChildIdsAsync(string listId, CancellationToken cancellationToken);

    /// <summary>
    /// Deletes ids in transactional batches of at most 100; on a batch failure caused by a missing id (404),
    /// deletes that batch's ids one by one, ignoring 404.
    /// </summary>
    Task DeleteManyAsync(string listId, IReadOnlyList<string> ids, CancellationToken cancellationToken);

    /// <summary>Deletes one document, ignoring 404.</summary>
    Task DeleteIfExistsAsync(string listId, string id, CancellationToken cancellationToken);
}
