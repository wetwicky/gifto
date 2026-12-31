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
        endpoints.MapPost("/v1/events/{eventId}/draw", DrawAsync)
            .WithName("runEventDraw").WithTags("events")
            .WithDescription("Run the exchange draw once per occurrence, as its organizer.")
            .Produces(204).Produces(401).Produces(403).Produces(404).Produces(409);
        endpoints.MapPost("/v1/events/{eventId}/draw-with-exclusions", DrawWithExclusionsAsync)
            .WithName("runEventDrawWithExclusions").WithTags("events")
            .WithDescription("Run the exchange draw using explicitly supplied excluded pairings.")
            .Produces(204).Produces(400).Produces(401).Produces(403).Produces(404).Produces(409).Produces(422);
        endpoints.MapGet("/v1/events/{eventId}/draw", GetDrawAsync)
            .WithName("getMyEventDraw").WithTags("events")
            .WithDescription("Read only my own exchange recipient.")
            .Produces<EventDrawResponse>(200).Produces(401).Produces(403).Produces(404).Produces(409);
    }

    private static Task<IResult> DrawAsync(
        string eventId, HttpContext context, ClaimsPrincipal principal, IUserStore users,
        ListSharingService sharing, IEventStore events, TimeProvider time, CancellationToken ct)
        => RunDrawAsync(eventId, null, false, context, principal, users, sharing, events, time, ct);

    private static Task<IResult> DrawWithExclusionsAsync(
        string eventId, DrawExclusionRequest request, HttpContext context, ClaimsPrincipal principal, IUserStore users,
        ListSharingService sharing, IEventStore events, TimeProvider time, CancellationToken ct)
        => RunDrawAsync(eventId, request.Exclusions, true, context, principal, users, sharing, events, time, ct);

    private static async Task<IResult> RunDrawAsync(
        string eventId, IReadOnlyList<DrawExclusion>? exclusions, bool constrained, HttpContext context,
        ClaimsPrincipal principal, IUserStore users, ListSharingService sharing, IEventStore events,
        TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        if (!Guid.TryParse(eventId, out var parsed)) return Results.NotFound();
        var current = await events.FindAsync(parsed.ToString("D"), ct);
        if (current is null || caller is null || current.Event.OrganizerId != caller) return Results.NotFound();
        var item = current.Event;
        if (item.Kind != "exchange" || item.ParticipantIds is null ||
            !item.ParticipantIds.Contains(caller))
            return Results.Conflict();
        var occurrence = CurrentOccurrence(item, time);
        if (occurrence is null || item.Draws?.ContainsKey(occurrence) == true) return Results.Conflict();
        if (constrained && !ExchangeDraw.ValidExclusions(item.ParticipantIds, exclusions)) return Results.BadRequest();
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        foreach (var id in item.ParticipantIds)
        {
            if ((await users.FindAsync(id, ct))?.User.Status != "active") return Results.Conflict();
            if (id != caller && (item.ParticipantVersions?.TryGetValue(id, out var version) != true ||
                !connections.Any(connection => connection.Id == id && connection.Version == version)))
                return Results.Conflict();
        }
        var assignments = constrained
            ? ExchangeDraw.CreateExcluding(item.ParticipantIds, exclusions)
            : ExchangeDraw.Create(item.ParticipantIds);
        if (assignments is null)
            return constrained
                ? Results.Problem(statusCode: 422, title: "No complete draw satisfies the supplied exclusions.",
                    extensions: new Dictionary<string, object?> { ["code"] = "draw_impossible" })
                : Results.Conflict();
        return await events.TryAssignDrawAsync(current, occurrence, assignments, ct) ? Results.NoContent() : Results.Conflict();
    }

    internal sealed record DrawExclusionRequest(IReadOnlyList<DrawExclusion>? Exclusions);

    private static async Task<IResult> GetDrawAsync(
        string eventId, HttpContext context, ClaimsPrincipal principal, IUserStore users,
        ListSharingService sharing, IRelationshipStore relationships, IEventStore events, TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        if (!Guid.TryParse(eventId, out var parsed)) return Results.NotFound();
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var current = await events.FindAsync(parsed.ToString("D"), ct);
        if (current is null || !CanRead(current.Event, caller!, connections)) return Results.NotFound();
        var item = current.Event;
        var occurrence = CurrentOccurrence(item, time);
        if (item.Kind != "exchange" || occurrence is null ||
            item.Draws?.TryGetValue(occurrence, out var assignments) != true || assignments is null) return Results.NotFound();
        if (!ExchangeDraw.IsValid(item.ParticipantIds, assignments)) return Results.Conflict();
        var recipientId = assignments[caller!];
        var recipient = await users.FindAsync(recipientId, ct);
        if (recipient?.User.Status != "active" ||
            recipientId != item.OrganizerId && !await HasOriginalConnectionAsync(item, recipientId, relationships, ct))
            return Results.Conflict();
        return await events.TryFenceAsync(current, ct)
            ? Results.Ok(new EventDrawResponse(recipientId, recipient.User.DisplayName))
            : Results.Conflict();
    }

    private static string? CurrentOccurrence(EventDocument item, TimeProvider time)
    {
        var date = item.Yearly
            ? GiftEvent.NextYearlyOccurrence(item.Date, DateOnly.FromDateTime(time.GetUtcNow().UtcDateTime))
            : item.Date;
        return date?.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);
    }

    private static async Task<IResult> CreateAsync(
        CreateEventRequest request, HttpContext context, ClaimsPrincipal principal,
        IUserStore users, ListSharingService sharing, IRelationshipStore relationships, IEventStore events, TimeProvider time, CancellationToken ct)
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
            model.Date, model.Target.TenThousandths, model.Target.Currency, time.GetUtcNow(), versions, request.Yearly);
        var created = await events.CreateAsync(document, ct);
        return Results.Created($"/v1/events/{id}", await ResponseAsync(created.Event, users, relationships, time, ct));
    }

    private static async Task<IResult> GetAsync(
        string eventId, HttpContext context, ClaimsPrincipal principal, IUserStore users,
        ListSharingService sharing, IRelationshipStore relationships, IEventStore events, TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        if (!Guid.TryParse(eventId, out var parsed)) return Results.NotFound();
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var current = await events.FindAsync(parsed.ToString("D"), ct);
        if (current is null || !CanRead(current.Event, caller!, connections)) return Results.NotFound();
        var response = await ResponseAsync(current.Event, users, relationships, time, ct);
        return await events.TryFenceAsync(current, ct) ? Results.Ok(response) : Results.Conflict();
    }

    private static async Task<IResult> ListAsync(
        HttpContext context, ClaimsPrincipal principal, IUserStore users,
        ListSharingService sharing, IRelationshipStore relationships, IEventStore events, TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var items = new List<EventResponse>();
        foreach (var id in await events.FindIdsByParticipantAsync(caller!, ct))
        {
            var current = await events.FindAsync(id, ct);
            if (current is null || !CanRead(current.Event, caller!, connections)) continue;
            var response = await ResponseAsync(current.Event, users, relationships, time, ct);
            if (!await events.TryFenceAsync(current, ct)) return Results.Conflict();
            items.Add(response);
        }
        return Results.Ok(new EventCollection(items.OrderBy(item => item.NextOccurrence ?? item.Date)
            .ThenBy(item => item.Id, StringComparer.Ordinal).ToArray()));
    }

    internal static bool CanRead(EventDocument item, string caller, IReadOnlyList<Connection> connections)
    {
        if (item.ParticipantIds is null || !item.ParticipantIds.Contains(caller)) return false;
        if (item.OrganizerId == caller) return true;
        return item.ParticipantVersions?.TryGetValue(caller, out var version) == true &&
            connections.Any(connection => connection.Id == item.OrganizerId && connection.Version == version);
    }

    private static async Task<EventResponse> ResponseAsync(
        EventDocument item, IUserStore users, IRelationshipStore relationships, TimeProvider time, CancellationToken ct)
    {
        string? beneficiaryName = null;
        if (item.Kind == "birthday" && item.BeneficiaryId is { } beneficiaryId &&
            item.ParticipantIds.Contains(beneficiaryId))
        {
            var beneficiary = await users.FindAsync(beneficiaryId, ct);
            if (beneficiary?.User.Status == "active" &&
                (beneficiaryId == item.OrganizerId || await HasOriginalConnectionAsync(item, beneficiaryId, relationships, ct)))
                beneficiaryName = beneficiary.User.DisplayName;
        }
        return new EventResponse(item.Id, item.OrganizerId, item.Kind, item.BeneficiaryId,
            item.ParticipantIds, item.Date, item.TargetTenThousandths, item.Currency, item.CreatedAt, beneficiaryName,
            item.Yearly, item.Yearly
                ? GiftEvent.NextYearlyOccurrence(item.Date, DateOnly.FromDateTime(time.GetUtcNow().UtcDateTime))
                : item.Date);
    }

    internal static async Task<bool> HasOriginalConnectionAsync(
        EventDocument item, string beneficiaryId, IRelationshipStore relationships, CancellationToken ct)
    {
        if (item.ParticipantVersions?.TryGetValue(beneficiaryId, out var version) != true) return false;
        foreach (var candidate in await relationships.FindForExportAsync(beneficiaryId, null, ct))
        {
            while (true)
            {
                ct.ThrowIfCancellationRequested();
                var stored = await relationships.FindAsync(candidate.Id, ct);
                if (stored is null) break;
                var relationship = stored.Relationship;
                var matches = relationship.Status == "connected" &&
                    (relationship.ConnectionVersion ?? "legacy") == version &&
                    (relationship.FirstUserId == beneficiaryId && relationship.SecondUserId == item.OrganizerId ||
                     relationship.SecondUserId == beneficiaryId && relationship.FirstUserId == item.OrganizerId);
                if (!matches) break;
                if (await relationships.TryReplaceAsync(relationship, stored.ETag, ct)) return true;
            }
        }
        return false;
    }
}

internal sealed record CreateEventRequest(
    string? Kind, string? BeneficiaryId, IReadOnlyList<string>? ParticipantIds,
    [property: JsonRequired] DateOnly Date,
    [property: JsonRequired, JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths,
    string? Currency, bool Yearly = false);
internal sealed record EventResponse(string Id, string OrganizerId, string Kind, string? BeneficiaryId,
    IReadOnlyList<string> ParticipantIds, DateOnly Date,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths, string Currency, DateTimeOffset CreatedAt,
    string? BeneficiaryDisplayName, bool Yearly, DateOnly? NextOccurrence);
internal sealed record EventCollection(IReadOnlyList<EventResponse> Items);
internal sealed record EventDrawResponse(string RecipientId, string? RecipientDisplayName);
