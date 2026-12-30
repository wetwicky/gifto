using System.Security.Claims;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class ReservationEndpoints
{
    public static void MapReservations(this IEndpointRouteBuilder endpoints)
    {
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
            "res:" + wish.Wish.Id, list.List.Id, "reservation", wish.Wish.Id, id!, "nothing", time.GetUtcNow());
        var outcome = await reservations.TryCreateAsync(list, wish, reservation, ct);
        return outcome switch
        {
            ReservationCreateOutcome.Created => Results.StatusCode(StatusCodes.Status201Created),
            ReservationCreateOutcome.AlreadyReserved => Results.Conflict(),
            _ => Results.Conflict(),
        };
    }
}
