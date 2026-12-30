using Gifto.Domain;

namespace Gifto.Infrastructure.Cosmos;

/// <summary>
/// A <c>wish</c> document co-located in the <c>lists</c> container under
/// <c>/listId</c> (architecture §8).
/// </summary>
public sealed record WishDocument(
    string Id,
    string ListId,
    string Type,
    string Name,
    string? Notes,
    DateTimeOffset CreatedAt,
    DateTimeOffset UpdatedAt,
    IReadOnlyList<string>? Links = null,
    WishAmount? Amount = null);

/// <summary>A wish as stored, with the Cosmos <c>_etag</c> of that version (quoted).</summary>
public sealed record StoredWish(WishDocument Wish, string ETag);

/// <summary>The result of a conditional replace: the new version, or why it did not happen.</summary>
public sealed record WishReplaceOutcome(StoredWish? Wish, bool NotFound);

public interface IWishStore
{
    /// <summary>All <c>type == "wish"</c> documents of the list partition, unordered.</summary>
    Task<IReadOnlyList<StoredWish>> ListAsync(string listId, CancellationToken cancellationToken);

    /// <summary>How many <c>type == "wish"</c> documents exist in the list partition.</summary>
    Task<int> CountAsync(string listId, CancellationToken cancellationToken);

    /// <summary>Point read of id = wishId in partition listId. Null when missing. Any type.</summary>
    Task<StoredWish?> FindAsync(string listId, string wishId, CancellationToken cancellationToken);

    Task<StoredWish> CreateAsync(WishDocument wish, CancellationToken cancellationToken);

    /// <summary>Replaces the wish only if its <c>_etag</c> is still <paramref name="ifMatchETag"/>.</summary>
    Task<WishReplaceOutcome> TryReplaceAsync(WishDocument wish, string ifMatchETag, CancellationToken cancellationToken);

    /// <summary>
    /// Deletes the wish and <c>res:&lt;wishId&gt;</c> if present.
    /// Returns <see langword="false"/> when the wish is already gone.
    /// </summary>
    Task<bool> DeleteWithReservationAsync(string listId, string wishId, CancellationToken cancellationToken);
}
