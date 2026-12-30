namespace Gifto.Infrastructure.Cosmos;

public sealed record ReservationDocument(
    string Id,
    string ListId,
    string Type,
    string WishId,
    string ReserverId,
    string Visibility,
    DateTimeOffset CreatedAt);

public enum ReservationCreateOutcome
{
    Created,
    AlreadyReserved,
    Changed,
}

public interface IReservationStore
{
    Task<IReadOnlyList<ReservationDocument>> ListAsync(string listId, CancellationToken cancellationToken);

    Task<ReservationCreateOutcome> TryCreateAsync(
        StoredList list,
        StoredWish wish,
        ReservationDocument reservation,
        CancellationToken cancellationToken);
}
