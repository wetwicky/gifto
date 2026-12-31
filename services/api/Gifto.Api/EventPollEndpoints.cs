using System.ComponentModel;
using System.Globalization;
using System.Security.Claims;
using System.Text.Json.Serialization;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class EventPollEndpoints
{
    public static void MapEventPolls(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/v1/event-polls", CreateAsync)
            .WithName("createEventPoll").WithTags("events")
            .WithDescription("Create an undated exchange with proposed dates.")
            .Produces<EventPollResponse>(201).Produces(400).Produces(401).Produces(403).Produces(404);
        endpoints.MapGet("/v1/event-polls", ListAsync)
            .WithName("listEventPolls").WithTags("events")
            .WithDescription("Read my undated exchanges and their vote totals.")
            .Produces<EventPollCollection>(200).Produces(401).Produces(403).Produces(409);
        endpoints.MapPut("/v1/event-polls/{eventId}/votes", VoteAsync)
            .WithName("voteEventPoll").WithTags("events")
            .WithDescription("Replace my votes for proposed dates.")
            .Produces(204).Produces(400).Produces(401).Produces(403).Produces(404).Produces(409);
        endpoints.MapPost("/v1/event-polls/{eventId}/finalize", FinalizeAsync)
            .WithName("finalizeEventPoll").WithTags("events")
            .WithDescription("Choose a proposed date and create the exchange event.")
            .Produces(204).Produces(400).Produces(401).Produces(403).Produces(404).Produces(409);
    }

    private static async Task<IResult> CreateAsync(
        CreateEventPollRequest request, HttpContext context, ClaimsPrincipal principal,
        IUserStore users, ListSharingService sharing, IEventPollStore polls, TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var options = ParseDates(request.Options);
        if (request.ParticipantIds is null || request.ParticipantIds.Any(string.IsNullOrWhiteSpace) ||
            !DatePollPolicy.ValidOptions(options)) return Results.BadRequest();
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var selected = request.ParticipantIds.Distinct(StringComparer.Ordinal).Where(id => id != caller).ToArray();
        if (selected.Any(id => !connections.Any(c => c.Id == id))) return Results.NotFound();
        var profile = await users.FindAsync(caller!, ct);
        if (profile?.User.Status != "active") return Results.NotFound();
        var model = GiftEvent.Create(new UserId(caller!), GiftEventKind.Exchange, null,
            selected.Select(id => new UserId(id)), options![0], request.TargetTenThousandths,
            request.Currency, profile.User.DefaultCurrency);
        if (model is null) return Results.BadRequest();
        var id = Guid.NewGuid().ToString("D");
        var versions = selected.ToDictionary(id => id, id => connections.Single(c => c.Id == id).Version, StringComparer.Ordinal);
        var poll = new EventPollDocument(id, id, "eventPoll", caller!,
            model.Participants.Select(p => p.Value).Order(StringComparer.Ordinal).ToArray(), versions,
            options.Order().ToArray(), new Dictionary<string, IReadOnlyList<DateOnly>>(StringComparer.Ordinal),
            model.Target.TenThousandths, model.Target.Currency, time.GetUtcNow());
        var stored = await polls.CreateAsync(poll, ct);
        return Results.Json(Response(stored.Poll, caller!), statusCode: StatusCodes.Status201Created);
    }

    private static async Task<IResult> ListAsync(
        HttpContext context, ClaimsPrincipal principal, IUserStore users, ListSharingService sharing,
        IEventPollStore polls, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var items = new List<EventPollResponse>();
        foreach (var id in await polls.FindIdsByParticipantAsync(caller!, ct))
        {
            var stored = await polls.FindAsync(id, ct);
            if (stored is null || !CanRead(stored.Poll, caller!, connections)) continue;
            if (!Valid(stored.Poll)) return Results.Conflict();
            if (!await polls.TryReplaceAsync(stored, stored.Poll, ct)) return Results.Conflict();
            items.Add(Response(stored.Poll, caller!));
        }
        return Results.Ok(new EventPollCollection(items.OrderBy(item => item.CreatedAt)
            .ThenBy(item => item.Id, StringComparer.Ordinal).ToArray()));
    }

    private static async Task<IResult> VoteAsync(
        string eventId, EventPollVoteRequest request, HttpContext context, ClaimsPrincipal principal,
        IUserStore users, ListSharingService sharing, IEventPollStore polls, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, email, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        if (!Guid.TryParse(eventId, out var parsed)) return Results.NotFound();
        var connections = await sharing.ConnectionsAsync(caller!, email!, ct);
        var current = await polls.FindAsync(parsed.ToString("D"), ct);
        if (current is null || !CanRead(current.Poll, caller!, connections)) return Results.NotFound();
        if (!Valid(current.Poll)) return Results.Conflict();
        var dates = ParseDates(request.Dates);
        if (!DatePollPolicy.ValidVote(current.Poll.Options, dates)) return Results.BadRequest();
        var votes = new Dictionary<string, IReadOnlyList<DateOnly>>(current.Poll.Votes, StringComparer.Ordinal);
        if (dates!.Count == 0) votes.Remove(caller!);
        else votes[caller!] = dates.Order().ToArray();
        return await polls.TryReplaceAsync(current, current.Poll with { Votes = votes }, ct)
            ? Results.NoContent() : Results.Conflict();
    }

    private static async Task<IResult> FinalizeAsync(
        string eventId, FinalizeEventPollRequest request, HttpContext context, ClaimsPrincipal principal,
        IUserStore users, IEventPollStore polls, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (caller, _, refusal) = await InvitationEndpoints.CallerAsync(principal, users, ct);
        if (refusal is not null) return refusal;
        if (!Guid.TryParse(eventId, out var parsed)) return Results.NotFound();
        var current = await polls.FindAsync(parsed.ToString("D"), ct);
        if (current is null || current.Poll.OrganizerId != caller) return Results.NotFound();
        var poll = current.Poll;
        if (!Valid(poll)) return Results.Conflict();
        if (!poll.Options.Contains(request.Date)) return Results.BadRequest();
        var result = new EventDocument(poll.Id, poll.ListId, "giftEvent", poll.OrganizerId, "exchange", null,
            poll.ParticipantIds, request.Date, poll.TargetTenThousandths, poll.Currency, poll.CreatedAt,
            poll.ParticipantVersions, PollHistory: new EventPollHistory(poll.Options, poll.Votes));
        return await polls.TryFinalizeAsync(current, result, ct) ? Results.NoContent() : Results.Conflict();
    }

    internal static bool CanRead(EventPollDocument poll, string caller, IReadOnlyList<Connection> connections) =>
        poll.ParticipantIds?.Contains(caller) == true &&
        (poll.OrganizerId == caller || poll.ParticipantVersions?.TryGetValue(caller, out var version) == true &&
            connections.Any(connection => connection.Id == poll.OrganizerId && connection.Version == version));

    internal static bool Valid(EventPollDocument poll) =>
        poll.ParticipantIds is not null && poll.ParticipantIds.Contains(poll.OrganizerId) &&
        poll.ParticipantIds.All(id => !string.IsNullOrWhiteSpace(id)) &&
        poll.ParticipantIds.Distinct(StringComparer.Ordinal).Count() == poll.ParticipantIds.Count &&
        DatePollPolicy.ValidOptions(poll.Options) && poll.Votes is not null &&
        poll.Votes.All(vote => poll.ParticipantIds.Contains(vote.Key) && DatePollPolicy.ValidVote(poll.Options, vote.Value));

    private static IReadOnlyList<DateOnly>? ParseDates(IReadOnlyList<string>? input)
    {
        if (input is null || input.Count > DatePollPolicy.MaxOptions) return null;
        var dates = new List<DateOnly>(input.Count);
        foreach (var value in input)
        {
            if (!DateOnly.TryParseExact(value, "yyyy-MM-dd", CultureInfo.InvariantCulture,
                DateTimeStyles.None, out var date)) return null;
            dates.Add(date);
        }
        return dates;
    }

    internal static string DateString(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private static EventPollResponse Response(EventPollDocument poll, string caller) =>
        new(poll.Id, poll.OrganizerId, poll.ParticipantIds, poll.TargetTenThousandths, poll.Currency, poll.CreatedAt,
            poll.Options.Select(date => new EventPollOption(date, poll.Votes.Values.Count(vote => vote.Contains(date)))).ToArray(),
            poll.Votes.TryGetValue(caller, out var ownVotes) ? ownVotes.Select(DateString).ToArray() : []);
}

internal sealed record CreateEventPollRequest(IReadOnlyList<string>? ParticipantIds, IReadOnlyList<string>? Options,
    [property: JsonRequired, JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths,
    string? Currency);
internal sealed record EventPollVoteRequest(IReadOnlyList<string>? Dates);
internal sealed record FinalizeEventPollRequest([property: JsonRequired] DateOnly Date);
internal sealed record EventPollOption(DateOnly Date,
    [property: JsonNumberHandling(JsonNumberHandling.Strict)] int Count);
internal sealed record EventPollResponse(string Id, string OrganizerId, IReadOnlyList<string> ParticipantIds,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths,
    string Currency, DateTimeOffset CreatedAt, IReadOnlyList<EventPollOption> Options, IReadOnlyList<string> MyVotes);
internal sealed record EventPollCollection(IReadOnlyList<EventPollResponse> Items);
