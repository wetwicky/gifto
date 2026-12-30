using System.Security.Claims;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class ReservationEndpoints
{
    public static void MapReservations(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/v1/my-reservations", MineAsync)
            .WithName("getMyReservations")
            .WithTags("lists")
            .WithDescription("List my reservation identifiers, including when list access has been revoked.")
            .Produces<OwnReservationCollection>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden);
        endpoints.MapDelete("/v1/lists/{listId}/wishes/{wishId}/reservation", CancelAsync)
            .WithName("cancelReservation")
            .WithTags("lists")
            .WithDescription("Cancel only my own reservation, even when list access has been revoked.")
            .Produces(StatusCodes.Status204NoContent)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound);
        endpoints.MapGet("/v1/lists/{listId}/reservations", ListAsync)
            .WithName("getListReservations")
            .WithTags("lists")
            .WithDescription("Reservation status for wishes on a list shared with me; unavailable to the list owner.")
            .Produces<ReservationStatusCollection>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound);
        endpoints.MapPost("/v1/lists/{listId}/wishes/{wishId}/reservation", ReserveAsync)
            .WithName("reserveWish")
            .WithTags("lists")
            .WithDescription("Reserve a wish on a list shared with me. Initially hidden from the list owner.")
            .Produces(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status409Conflict);
    }

    private static async Task<IResult> MineAsync(
        HttpContext context, ClaimsPrincipal user, IUserStore users, IReservationStore reservations, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, refusal) = await ReserverAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }
        var items = (await reservations.ListForReserverAsync(id!, ct))
            .Select(r => new OwnReservation(r.ListId, r.WishId, r.CreatedAt, r.Token)).ToList();
        return Results.Ok(new OwnReservationCollection(items));
    }

    private static async Task<IResult> CancelAsync(
        string listId, string wishId, string token, HttpContext context, ClaimsPrincipal user,
        IUserStore users, IReservationStore reservations, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, refusal) = await ReserverAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }
        if (!Guid.TryParse(listId, out var list) || !Guid.TryParse(wishId, out var wish))
        {
            return Results.NotFound();
        }
        return await reservations.TryCancelAsync(list.ToString("D"), wish.ToString("D"), id!, token, ct)
            ? Results.NoContent()
            : Results.NotFound();
    }

    private static async Task<(string? Id, IResult? Refusal)> ReserverAsync(
        ClaimsPrincipal user, IUserStore users, CancellationToken ct)
    {
        var uid = user.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(uid))
        {
            return (null, Results.Unauthorized());
        }
        var id = UserIds.ForAuthUid(uid);
        var profile = await users.FindAsync(id, ct);
        return profile?.User.Status == "active"
            ? (id, null)
            : (null, Results.StatusCode(StatusCodes.Status403Forbidden));
    }

    private static async Task<IResult> ListAsync(
        string listId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        ListSharingService sharing,
        IReservationStore reservations,
        CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }
        var connections = await sharing.ConnectionsAsync(id!, email!, ct);
        var list = await sharing.ReadableAsync(listId, id!, connections, ct);
        if (list is null || list.List.OwnerId == id)
        {
            return Results.NotFound();
        }

        var items = new List<ReservationStatus>();
        foreach (var reservation in await reservations.ListAsync(list.List.Id, ct))
        {
            var profile = await users.FindAsync(reservation.ReserverId, ct);
            var name = profile?.User.Status == "active" ? profile.User.DisplayName : null;
            var mine = reservation.ReserverId == id;
            items.Add(new ReservationStatus(reservation.WishId,
                string.IsNullOrWhiteSpace(name) ? null : name, mine, mine ? reservation.Token : null));
        }
        if (!await sharing.FenceAsync(list, ct))
        {
            return Results.NotFound();
        }
        return Results.Ok(new ReservationStatusCollection(items));
    }

    private static async Task<IResult> ReserveAsync(
        string listId,
        string wishId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IWishStore wishes,
        ListSharingService sharing,
        IReservationStore reservations,
        TimeProvider time,
        CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }

        var connections = await sharing.ConnectionsAsync(id!, email!, ct);
        var list = await sharing.ReadableAsync(listId, id!, connections, ct);
        if (list is null || list.List.OwnerId == id || !Guid.TryParse(wishId, out var parsed))
        {
            return Results.NotFound();
        }

        var wish = await wishes.FindAsync(list.List.Id, parsed.ToString("D"), ct);
        if (wish is null || wish.Wish.Type != "wish")
        {
            return Results.NotFound();
        }

        var reservation = new ReservationDocument(
            "res:" + wish.Wish.Id, list.List.Id, "reservation", wish.Wish.Id, id!, "nothing", time.GetUtcNow(), Guid.NewGuid().ToString("D"));
        var outcome = await reservations.TryCreateAsync(list, wish, reservation, ct);
        return outcome switch
        {
            ReservationCreateOutcome.Created => Results.StatusCode(StatusCodes.Status201Created),
            ReservationCreateOutcome.AlreadyReserved => Results.Conflict(),
            _ => Results.Conflict(),
        };
    }
}

internal sealed record ReservationStatus(string WishId, string? DisplayName, bool IsMine, string? Token);
internal sealed record ReservationStatusCollection(IReadOnlyList<ReservationStatus> Items);
internal sealed record OwnReservation(string ListId, string WishId, DateTimeOffset CreatedAt, string Token);
internal sealed record OwnReservationCollection(IReadOnlyList<OwnReservation> Items);
