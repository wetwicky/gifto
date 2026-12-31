using System.Security.Claims;
using System.ComponentModel;
using System.Text.Json.Serialization;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class EventEndpoints
{
    public static void MapEvents(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/v1/events", CreateAsync)
            .WithName("createEvent").WithTags("events")
            .WithDescription("Create a dated event with connected participants.")
            .Produces<EventResponse>(201).Produces(400).Produces(401).Produces(403).Produces(404);
        endpoints.MapGet("/v1/events", ListAsync)
            .WithName("listEvents").WithTags("events")
            .WithDescription("Events visible to the signed-in participant.")
            .Produces<EventCollection>(200).Produces(401).Produces(403).Produces(409);
        endpoints.MapGet("/v1/events/{eventId}", GetAsync)
            .WithName("getEvent").WithTags("events")
            .WithDescription("Read an event visible to the signed-in participant.")
            .Produces<EventResponse>(200).Produces(401).Produces(403).Produces(404).Produces(409);
    }

    private static async Task<IResult> CreateAsync(
        CreateEventRequest request, HttpContext context, ClaimsPrincipal principal,
        IUserStore users, ListSharingService sharing, IEventStore events, TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        if (request.ParticipantIds is null || request.ParticipantIds.Any(string.IsNullOrWhiteSpace))
            return Results.BadRequest();
        var kind = request.Kind switch
        {
            "birthday" => GiftEventKind.Birthday,
            "exchange" => GiftEventKind.Exchange,
            _ => (GiftEventKind?)null,
        };
        if (kind is null || request.Date == default || request.BeneficiaryId is not null && string.IsNullOrWhiteSpace(request.BeneficiaryId))
            return Results.BadRequest();
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var selected = request.ParticipantIds.Distinct(StringComparer.Ordinal).Where(id => id != caller).ToArray();
        if (selected.Any(id => !connections.Any(c => c.Id == id))) return Results.NotFound();
        var profile = await users.FindAsync(caller!, ct);
        if (profile?.User.Status != "active") return Results.NotFound();
        var model = GiftEvent.Create(new UserId(caller!), kind.Value,
            request.BeneficiaryId is null ? null : new UserId(request.BeneficiaryId),
            selected.Select(id => new UserId(id)), request.Date, request.TargetTenThousandths,
            request.Currency, profile.User.DefaultCurrency);
        if (model is null) return Results.BadRequest();
        var id = Guid.NewGuid().ToString("D");
        var versions = selected.ToDictionary(id => id, id => connections.Single(c => c.Id == id).Version, StringComparer.Ordinal);
        var document = new EventDocument(id, id, "giftEvent", caller!, request.Kind!, request.BeneficiaryId,
            model.Participants.Select(p => p.Value).Order(StringComparer.Ordinal).ToArray(),
            model.Date, model.Target.TenThousandths, model.Target.Currency, time.GetUtcNow(), versions);
        var created = await events.CreateAsync(document, ct);
        return Results.Created($"/v1/events/{id}", Response(created.Event));
    }

    private static async Task<IResult> GetAsync(
        string eventId, HttpContext context, ClaimsPrincipal principal, IUserStore users,
        ListSharingService sharing, IEventStore events, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        if (!Guid.TryParse(eventId, out var parsed)) return Results.NotFound();
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var current = await events.FindAsync(parsed.ToString("D"), ct);
        if (current is null || !CanRead(current.Event, caller!, connections)) return Results.NotFound();
        return await events.TryFenceAsync(current, ct) ? Results.Ok(Response(current.Event)) : Results.Conflict();
    }

    private static async Task<IResult> ListAsync(
        HttpContext context, ClaimsPrincipal principal, IUserStore users,
        ListSharingService sharing, IEventStore events, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var items = new List<EventDocument>();
        foreach (var id in await events.FindIdsByParticipantAsync(caller!, ct))
        {
            var current = await events.FindAsync(id, ct);
            if (current is null || !CanRead(current.Event, caller!, connections)) continue;
            if (!await events.TryFenceAsync(current, ct)) return Results.Conflict();
            items.Add(current.Event);
        }
        return Results.Ok(new EventCollection(items.OrderBy(item => item.Date)
            .ThenBy(item => item.Id, StringComparer.Ordinal).Select(Response).ToArray()));
    }

    private static bool CanRead(EventDocument item, string caller, IReadOnlyList<Connection> connections)
    {
        if (item.ParticipantIds is null || !item.ParticipantIds.Contains(caller)) return false;
        if (item.OrganizerId == caller) return true;
        return item.ParticipantVersions?.TryGetValue(caller, out var version) == true &&
            connections.Any(connection => connection.Id == item.OrganizerId && connection.Version == version);
    }

    private static EventResponse Response(EventDocument item) =>
        new(item.Id, item.OrganizerId, item.Kind, item.BeneficiaryId, item.ParticipantIds,
            item.Date, item.TargetTenThousandths, item.Currency, item.CreatedAt);
}

internal sealed record CreateEventRequest(
    string? Kind, string? BeneficiaryId, IReadOnlyList<string>? ParticipantIds,
    [property: JsonRequired] DateOnly Date,
    [property: JsonRequired, JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths,
    string? Currency);
internal sealed record EventResponse(string Id, string OrganizerId, string Kind, string? BeneficiaryId,
    IReadOnlyList<string> ParticipantIds, DateOnly Date,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths, string Currency, DateTimeOffset CreatedAt);
internal sealed record EventCollection(IReadOnlyList<EventResponse> Items);
