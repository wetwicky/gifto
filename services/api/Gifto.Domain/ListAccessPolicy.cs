namespace Gifto.Domain;

public enum ListStatus
{
    Active,
    Deleting,
}

public sealed class ListAccessSnapshot
{
    public ListAccessSnapshot(UserId ownerId, ListStatus status, IEnumerable<UserId> grants)
    {
        ArgumentNullException.ThrowIfNull(grants);
        OwnerId = ownerId;
        Status = status;
        Grants = grants.ToHashSet();
    }

    public UserId OwnerId { get; }

    public ListStatus Status { get; }

    public IReadOnlySet<UserId> Grants { get; }
}

public enum AccessDecision
{
    Allowed,
    NotFound,
}

public enum ShareDecision
{
    Allowed,
    NotFound,
    NotAConnection,
}

public enum ReserveDecision
{
    Allowed,
    NotFound,
    WishMissing,
    AlreadyReserved,
}

public static class ListAccessPolicy
{
    public static AccessDecision Read(ListAccessSnapshot list, UserId viewer, bool hasConnection)
    {
        if (!IsActive(list))
        {
            return AccessDecision.NotFound;
        }

        if (viewer == list.OwnerId || (hasConnection && list.Grants.Contains(viewer)))
        {
            return AccessDecision.Allowed;
        }

        return AccessDecision.NotFound;
    }

    public static AccessDecision Write(ListAccessSnapshot list, UserId viewer) =>
        OwnerOnly(list, viewer);

    public static ShareDecision Share(ListAccessSnapshot list, UserId viewer, bool targetIsConnection)
    {
        if (!IsOwner(list, viewer))
        {
            return ShareDecision.NotFound;
        }

        return targetIsConnection ? ShareDecision.Allowed : ShareDecision.NotAConnection;
    }

    public static AccessDecision Unshare(ListAccessSnapshot list, UserId viewer) =>
        OwnerOnly(list, viewer);

    public static ReserveDecision Reserve(
        ListAccessSnapshot list,
        UserId viewer,
        bool hasConnection,
        bool wishExists,
        bool alreadyReserved)
    {
        var canReserve = IsActive(list)
            && viewer != list.OwnerId
            && hasConnection
            && list.Grants.Contains(viewer);
        if (!canReserve)
        {
            return ReserveDecision.NotFound;
        }

        if (!wishExists)
        {
            return ReserveDecision.WishMissing;
        }

        if (alreadyReserved)
        {
            return ReserveDecision.AlreadyReserved;
        }

        return ReserveDecision.Allowed;
    }

    public static AccessDecision ChangeVisibility(ListAccessSnapshot list, UserId viewer, UserId reserverId) =>
        ReserverOnly(list, viewer, reserverId);

    public static AccessDecision CancelReservation(ListAccessSnapshot list, UserId viewer, UserId reserverId) =>
        ReserverOnly(list, viewer, reserverId);

    private static AccessDecision OwnerOnly(ListAccessSnapshot list, UserId viewer) =>
        IsOwner(list, viewer) ? AccessDecision.Allowed : AccessDecision.NotFound;

    private static AccessDecision ReserverOnly(ListAccessSnapshot list, UserId viewer, UserId reserverId) =>
        IsActive(list) && viewer == reserverId ? AccessDecision.Allowed : AccessDecision.NotFound;

    private static bool IsOwner(ListAccessSnapshot list, UserId viewer) =>
        IsActive(list) && viewer == list.OwnerId;

    private static bool IsActive(ListAccessSnapshot list) => list.Status == ListStatus.Active;
}
