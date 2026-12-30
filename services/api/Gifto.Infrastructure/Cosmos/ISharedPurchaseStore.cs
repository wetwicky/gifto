namespace Gifto.Infrastructure.Cosmos;

public sealed record PurchaseParticipant(string UserId, long AmountTenThousandths, string? ConnectionVersion = null);

public sealed record SharedPurchaseDocument(
    string Id,
    string ListId,
    string Type,
    string WishId,
    string ReserverId,
    string ListOwnerId,
    string Currency,
    IReadOnlyList<PurchaseParticipant> Participants,
    bool Settled,
    DateTimeOffset CreatedAt);

public sealed record StoredPurchase(SharedPurchaseDocument Purchase, string ETag);
public sealed record StoredPurchaseReservation(ReservationDocument Reservation, string ETag);

public interface ISharedPurchaseStore
{
    Task<StoredPurchaseReservation?> FindReservationAsync(string listId, string wishId, CancellationToken cancellationToken);

    Task<StoredPurchase?> FindAsync(string listId, string purchaseId, CancellationToken cancellationToken);

    /// <summary>Returns candidates only; callers must re-read and authorize each purchase.</summary>
    Task<IReadOnlyList<SharedPurchaseDocument>> FindForUserAsync(string userId, CancellationToken cancellationToken);

    Task<bool> TryCreateAsync(StoredList list, StoredWish wish, StoredPurchaseReservation reservation,
        SharedPurchaseDocument purchase, CancellationToken cancellationToken);

    Task<bool> TryReplaceAsync(StoredList list, StoredPurchaseReservation reservation, StoredPurchase current,
        SharedPurchaseDocument updated, CancellationToken cancellationToken);

    Task<bool> TryFenceActiveAsync(StoredList list, StoredPurchaseReservation reservation, StoredPurchase current,
        CancellationToken cancellationToken);

    Task<bool> TryFenceAsync(StoredPurchase current, CancellationToken cancellationToken);
}
