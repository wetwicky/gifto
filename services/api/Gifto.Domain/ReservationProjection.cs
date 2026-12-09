namespace Gifto.Domain;

public enum ReservationVisibility
{
    Nothing,
    ReservedAnonymous,
    Full,
}

public sealed record Reservation(UserId ReserverId, ReservationVisibility Visibility);

public sealed record ReservationView(bool IsReserved, string? ReservedByDisplayName, bool IsMine);

public static class ReservationProjection
{
    // viewer == list owner: show only what the reserver allowed (US-GFT-23).
    // viewer == anyone else with access: reserved + who (US-GFT-21).
    public static ReservationView? For(UserId viewer, UserId listOwner, Reservation? r, Func<UserId, string> name)
    {
        if (r is null)
        {
            return null;
        }

        if (!Enum.IsDefined(r.Visibility))
        {
            throw new ArgumentOutOfRangeException(nameof(r), r.Visibility, "Unknown reservation visibility.");
        }

        if (viewer == listOwner)
        {
            return r.Visibility switch
            {
                ReservationVisibility.Nothing => null,
                ReservationVisibility.ReservedAnonymous => new ReservationView(true, null, false),
                ReservationVisibility.Full => new ReservationView(true, name(r.ReserverId), false),
                _ => throw new ArgumentOutOfRangeException(nameof(r), r.Visibility, "Unknown reservation visibility."),
            };
        }

        return new ReservationView(true, name(r.ReserverId), r.ReserverId == viewer);
    }
}
