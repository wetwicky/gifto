using System.Text.Json.Serialization;

namespace Gifto.Infrastructure.Cosmos;

public sealed record ReservationDocument(
    string Id,
    string ListId,
    string Type,
    string WishId,
    string ReserverId,
    string Visibility,
    DateTimeOffset CreatedAt,
    string Token,
    [property: JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] string? PurchaseId = null);

public enum ReservationCreateOutcome
{
    Created,
    AlreadyReserved,
    Changed,
}

public interface IReservationStore
{
    Task<IReadOnlyList<ReservationDocument>> ListAsync(string listId, CancellationToken cancellationToken);

    Task<IReadOnlyList<ReservationDocument>> ListVisibleForOwnerAsync(string listId, CancellationToken cancellationToken);

    Task<IReadOnlyList<ReservationDocument>> ListForReserverAsync(string reserverId, CancellationToken cancellationToken);

    Task<bool> TryCancelAsync(string listId, string wishId, string reserverId, string token, CancellationToken cancellationToken);

    Task<bool> TrySetVisibilityAsync(string listId, string wishId, string reserverId, string token, string visibility, CancellationToken cancellationToken);

    Task<ReservationCreateOutcome> TryCreateAsync(
        StoredList list,
        StoredWish wish,
        ReservationDocument reservation,
        CancellationToken cancellationToken);
}
