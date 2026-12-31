using System.Security.Claims;
using System.ComponentModel;
using System.Text.Json.Serialization;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class SharedPurchaseEndpoints
{
    private const string Path = "/v1/lists/{listId}/wishes/{wishId}/shared-purchase";

    public static void MapSharedPurchases(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost(Path, CreateAsync)
            .WithName("createSharedPurchase").WithTags("purchases")
            .WithDescription("Create a shared purchase for my current reservation.")
            .Produces<SharedPurchaseResponse>(201).Produces(400).Produces(401).Produces(403).Produces(404).Produces(409);
        endpoints.MapGet(Path, GetAsync)
            .WithName("getSharedPurchase").WithTags("purchases")
            .WithDescription("Read the shared purchase for my current reservation.")
            .Produces<SharedPurchaseResponse>(200).Produces(401).Produces(403).Produces(404).Produces(409);
        endpoints.MapPut(Path + "/participants/{participantId}", SetParticipantAsync)
            .WithName("setSharedPurchaseParticipant").WithTags("purchases")
            .WithDescription("Set one participant's amount in the purchase currency.")
            .Produces<SharedPurchaseResponse>(200).Produces(400).Produces(401).Produces(403).Produces(404).Produces(409);
        endpoints.MapDelete(Path + "/participants/{participantId}", RemoveParticipantAsync)
            .WithName("removeSharedPurchaseParticipant").WithTags("purchases")
            .WithDescription("Remove a participant before the purchase is settled.")
            .Produces<SharedPurchaseResponse>(200).Produces(401).Produces(403).Produces(404).Produces(409);
        endpoints.MapGet("/v1/me/shared-purchase-invitations", InvitationsAsync)
            .WithName("getSharedPurchaseInvitations").WithTags("purchases")
            .WithDescription("View my current in-app shared purchase invitations.")
            .Produces<PurchaseInvitationCollection>(200).Produces(401).Produces(403).Produces(409);
    }

    private static async Task<IResult> CreateAsync(
        string listId, string wishId, string token, CreateSharedPurchaseRequest request,
        HttpContext context, ClaimsPrincipal principal, IUserStore users, IListStore lists, IWishStore wishes,
        ListSharingService sharing, ISharedPurchaseStore store, TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (user, refusal) = await CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var (sharingId, email, sharingRefusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (sharingRefusal is not null) return sharingRefusal;
        var connections = await sharing.ConnectionsAsync(sharingId!, email!, ct);
        var readable = await sharing.ReadableAsync(listId, sharingId!, connections, ct);
        if (readable is null || readable.List.OwnerId == sharingId) return Results.NotFound();
        var access = await AccessAsync(listId, wishId, token, user!.User.Id, lists, store, ct);
        if (access is null) return Results.NotFound();
        if (access.List.ETag != readable.ETag) return Results.Conflict();
        if (access.Reservation.Reservation.PurchaseId is not null) return Results.Conflict();
        var wish = await wishes.FindAsync(access.List.List.Id, access.Reservation.Reservation.WishId, ct);
        if (wish is null || wish.Wish.Type != "wish") return Results.NotFound();
        var model = SharedPurchase.Create(new UserId(user.User.Id), new UserId(access.List.List.OwnerId),
            wish.Wish.Amount, request.Currency, user.User.DefaultCurrency);
        if (model is null) return Results.BadRequest();

        var purchase = new SharedPurchaseDocument("purchase:" + Guid.NewGuid().ToString("D"),
            access.List.List.Id, "sharedPurchase", wish.Wish.Id, user.User.Id, access.List.List.OwnerId,
            model.Currency, [], false, time.GetUtcNow());
        return await store.TryCreateAsync(access.List, wish, access.Reservation, purchase, ct)
            ? Results.Json(Response(purchase), statusCode: StatusCodes.Status201Created)
            : Results.Conflict();
    }

    private static async Task<IResult> GetAsync(
        string listId, string wishId, string token, HttpContext context, ClaimsPrincipal principal,
        IUserStore users, IListStore lists, ISharedPurchaseStore store, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (user, refusal) = await CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var access = await AccessAsync(listId, wishId, token, user!.User.Id, lists, store, ct);
        var purchase = await PurchaseAsync(access, store, ct);
        if (access is null || purchase is null) return Results.NotFound();
        if (Restore(purchase.Purchase) is null) return Results.Conflict();
        return await store.TryFenceActiveAsync(access.List, access.Reservation, purchase, ct)
            ? Results.Ok(Response(purchase.Purchase))
            : Results.Conflict();
    }

    private static async Task<IResult> SetParticipantAsync(
        string listId, string wishId, string participantId, string token, SetPurchaseParticipantRequest request,
        HttpContext context, ClaimsPrincipal principal, IUserStore users, IListStore lists,
        ListSharingService sharing, ISharedPurchaseStore store, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (user, refusal) = await CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var access = await AccessAsync(listId, wishId, token, user!.User.Id, lists, store, ct);
        var purchase = await PurchaseAsync(access, store, ct);
        if (access is null || purchase is null || string.IsNullOrWhiteSpace(participantId)) return Results.NotFound();
        var model = Restore(purchase.Purchase);
        if (model is null) return Results.Conflict();
        var participant = new UserId(participantId);
        var (decision, updated) = model.SetParticipant(new UserId(user.User.Id), participant, request.AmountTenThousandths);
        if (decision != PurchaseChangeDecision.Allowed) return Decision(decision);
        string? connectionVersion = null;
        if (participantId != user.User.Id && !model.Participants.ContainsKey(participant))
        {
            var email = string.Equals(principal.FindFirstValue("email_verified"), "true", StringComparison.OrdinalIgnoreCase)
                ? InvitationEndpoints.NormalizeEmail(principal.FindFirstValue("email")) : null;
            if (email is null) return Results.NotFound();
            var connection = (await sharing.ConnectionsAsync(user.User.Id, email, ct))
                .SingleOrDefault(c => c.Id == participantId);
            if (connection is null) return Results.NotFound();
            connectionVersion = connection.Version;
        }
        return await SaveAsync(access, purchase, updated, store, ct, participantId, connectionVersion);
    }

    private static async Task<IResult> RemoveParticipantAsync(
        string listId, string wishId, string participantId, string token,
        HttpContext context, ClaimsPrincipal principal, IUserStore users, IListStore lists,
        ISharedPurchaseStore store, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (user, refusal) = await CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var access = await AccessAsync(listId, wishId, token, user!.User.Id, lists, store, ct);
        var purchase = await PurchaseAsync(access, store, ct);
        if (access is null || purchase is null || string.IsNullOrWhiteSpace(participantId)) return Results.NotFound();
        var model = Restore(purchase.Purchase);
        if (model is null) return Results.Conflict();
        var (decision, updated) = model.RemoveParticipant(new UserId(user.User.Id), new UserId(participantId));
        return decision == PurchaseChangeDecision.Allowed
            ? await SaveAsync(access, purchase, updated, store, ct)
            : Decision(decision);
    }

    private static async Task<IResult> SaveAsync(Access access, StoredPurchase current, SharedPurchase model,
        ISharedPurchaseStore store, CancellationToken ct, string? newParticipantId = null, string? connectionVersion = null)
    {
        var updated = current.Purchase with
        {
            Participants = model.Participants.OrderBy(p => p.Key.Value, StringComparer.Ordinal)
                .Select(p => new PurchaseParticipant(p.Key.Value, p.Value,
                    current.Purchase.Participants.FirstOrDefault(old => old.UserId == p.Key.Value)?.ConnectionVersion ??
                    (p.Key.Value == newParticipantId ? connectionVersion : null))).ToArray(),
        };
        return await store.TryReplaceAsync(access.List, access.Reservation, current, updated, ct)
            ? Results.Ok(Response(updated))
            : Results.Conflict();
    }

    private static async Task<IResult> InvitationsAsync(
        HttpContext context, ClaimsPrincipal principal, IUserStore users, IListStore lists,
        ListSharingService sharing, ISharedPurchaseStore store, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var items = new List<PurchaseInvitation>();
        foreach (var candidate in await store.FindForUserAsync(caller!, ct))
        {
            var current = await store.FindAsync(candidate.ListId, candidate.Id, ct);
            var purchase = current?.Purchase;
            if (purchase is null || purchase.Id != candidate.Id || purchase.ListId != candidate.ListId || purchase.Settled ||
                purchase.ListOwnerId == caller || purchase.ReserverId == caller || Restore(purchase) is null)
                continue;
            var participant = purchase.Participants.SingleOrDefault(p => p.UserId == caller);
            if (participant?.ConnectionVersion is null) continue;
            var connection = connections.SingleOrDefault(c =>
                c.Id == purchase.ReserverId && c.Version == participant.ConnectionVersion);
            if (connection is null) continue;
            var list = await lists.FindAsync(purchase.ListId, ct);
            var reservation = await store.FindReservationAsync(purchase.ListId, purchase.WishId, ct);
            if (list is null || reservation is null ||
                list.List.Type != "list" || list.List.Status != "active" ||
                list.List.Id != purchase.ListId || list.List.OwnerId != purchase.ListOwnerId ||
                reservation.Reservation.Type != "reservation" ||
                reservation.Reservation.Id != "res:" + purchase.WishId ||
                reservation.Reservation.ListId != purchase.ListId ||
                reservation.Reservation.WishId != purchase.WishId ||
                reservation.Reservation.ReserverId != purchase.ReserverId ||
                reservation.Reservation.PurchaseId != purchase.Id) continue;
            if (!await store.TryFenceActiveAsync(list, reservation, current!, ct)) return Results.Conflict();
            items.Add(new PurchaseInvitation(purchase.Id, connection.DisplayName,
                participant.AmountTenThousandths, purchase.Currency, purchase.CreatedAt));
        }
        return Results.Ok(new PurchaseInvitationCollection(items.OrderBy(p => p.CreatedAt)
            .ThenBy(p => p.Id, StringComparer.Ordinal).ToArray()));
    }

    private static IResult Decision(PurchaseChangeDecision decision) => decision switch
    {
        PurchaseChangeDecision.InvalidAmount => Results.BadRequest(),
        PurchaseChangeDecision.Settled => Results.Conflict(),
        _ => Results.NotFound(),
    };

    private static SharedPurchase? Restore(SharedPurchaseDocument purchase)
    {
        if (purchase.Type != "sharedPurchase" || string.IsNullOrWhiteSpace(purchase.ReserverId) ||
            string.IsNullOrWhiteSpace(purchase.ListOwnerId) || purchase.Participants is null ||
            purchase.Participants.Any(p => string.IsNullOrWhiteSpace(p.UserId)) ||
            purchase.Participants.Select(p => p.UserId).Distinct(StringComparer.Ordinal).Count() != purchase.Participants.Count)
            return null;
        return SharedPurchase.Restore(new UserId(purchase.ReserverId), new UserId(purchase.ListOwnerId), purchase.Currency,
            purchase.Participants.ToDictionary(p => new UserId(p.UserId), p => p.AmountTenThousandths), purchase.Settled);
    }

    private static SharedPurchaseResponse Response(SharedPurchaseDocument purchase) =>
        new(purchase.Currency, purchase.Participants.Select(p => new SharedPurchaseParticipantResponse(
            p.UserId, p.AmountTenThousandths)).ToArray(), purchase.Settled);

    private static async Task<(StoredUser? User, IResult? Refusal)> CallerAsync(
        ClaimsPrincipal principal, IUserStore users, CancellationToken ct)
    {
        var uid = principal.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(uid)) return (null, Results.Unauthorized());
        var user = await users.FindAsync(UserIds.ForAuthUid(uid), ct);
        return user?.User.Status == "active" ? (user, null) : (null, Results.StatusCode(403));
    }

    private static async Task<Access?> AccessAsync(string listId, string wishId, string token, string callerId,
        IListStore lists, ISharedPurchaseStore store, CancellationToken ct)
    {
        if (!Guid.TryParse(listId, out var listGuid) || !Guid.TryParse(wishId, out var wishGuid) ||
            string.IsNullOrWhiteSpace(token)) return null;
        var list = await lists.FindAsync(listGuid.ToString("D"), ct);
        var reservation = await store.FindReservationAsync(listGuid.ToString("D"), wishGuid.ToString("D"), ct);
        if (list?.List.Type != "list" || list.List.Status != "active" || list.List.OwnerId == callerId ||
            reservation?.Reservation.Type != "reservation" || reservation.Reservation.ReserverId != callerId ||
            reservation.Reservation.Token != token || reservation.Reservation.ListId != list.List.Id ||
            reservation.Reservation.WishId != wishGuid.ToString("D"))
            return null;
        return new Access(list, reservation);
    }

    private static async Task<StoredPurchase?> PurchaseAsync(Access? access, ISharedPurchaseStore store, CancellationToken ct)
    {
        var id = access?.Reservation.Reservation.PurchaseId;
        if (id is null) return null;
        var purchase = await store.FindAsync(access!.List.List.Id, id, ct);
        var r = access.Reservation.Reservation;
        return purchase?.Purchase.Type == "sharedPurchase" && purchase.Purchase.Id == id &&
            purchase.Purchase.ListId == r.ListId && purchase.Purchase.WishId == r.WishId &&
            purchase.Purchase.ReserverId == r.ReserverId && purchase.Purchase.ListOwnerId == access.List.List.OwnerId
            ? purchase : null;
    }

    private sealed record Access(StoredList List, StoredPurchaseReservation Reservation);
}

internal sealed record CreateSharedPurchaseRequest(string? Currency);
internal sealed record SetPurchaseParticipantRequest(
    [property: JsonRequired, JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long AmountTenThousandths);
internal sealed record SharedPurchaseResponse(string Currency, IReadOnlyList<SharedPurchaseParticipantResponse> Participants, bool Settled);
internal sealed record SharedPurchaseParticipantResponse(string UserId,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long AmountTenThousandths);
internal sealed record PurchaseInvitationCollection(IReadOnlyList<PurchaseInvitation> Items);
internal sealed record PurchaseInvitation(string Id, string? InviterDisplayName,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long AmountTenThousandths,
    string Currency, DateTimeOffset CreatedAt);
