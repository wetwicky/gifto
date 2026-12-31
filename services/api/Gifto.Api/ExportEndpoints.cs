using System.Security.Claims;
using System.ComponentModel;
using System.Text.Json.Serialization;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class ExportEndpoints
{
    public static void MapExport(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/v1/me/export", GetAsync)
            .WithName("exportMyData")
            .WithTags("profile")
            .WithDescription("Export the signed-in person's stored app data as JSON. Data is read across collections and is not an atomic snapshot.")
            .Produces<PersonalDataExport>(200)
            .Produces(401)
            .Produces(403)
            .Produces(409);
    }

    private static async Task<IResult> GetAsync(
        HttpContext context, ClaimsPrincipal principal, IUserStore users, IListStore lists, IWishStore wishes,
        IReservationStore reservations, IRelationshipStore relationships, IReportStore reports, IEventStore events,
        ISharedPurchaseStore purchases, IEventPollStore polls, ListSharingService sharing,
        TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var uid = principal.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(uid)) return Results.Unauthorized();
        var id = UserIds.ForAuthUid(uid);
        var stored = await users.FindAsync(id, ct);
        if (stored?.User.Status != "active") return OnboardingRequired();

        var email = string.Equals(principal.FindFirstValue("email_verified"), "true", StringComparison.OrdinalIgnoreCase)
            ? InvitationEndpoints.NormalizeEmail(principal.FindFirstValue("email")) : null;
        var owned = new List<ExportList>();
        foreach (var candidate in await lists.ListActiveByOwnerAsync(id, ct))
        {
            var current = await lists.FindAsync(candidate.List.Id, ct);
            if (current?.List.OwnerId != id || current.List.Status != "active") continue;
            var children = await wishes.ListAsync(current.List.Id, ct);
            var after = await lists.FindAsync(current.List.Id, ct);
            if (after?.ETag != current.ETag) return Results.Conflict();
            var list = current.List;
            owned.Add(new ExportList(list.Id, list.Name, list.CreatedAt, list.UpdatedAt,
                list.Grants.Order(StringComparer.Ordinal).ToArray(),
                children.Select(w => w.Wish).OrderBy(w => w.CreatedAt).ThenBy(w => w.Id, StringComparer.Ordinal)
                    .Select(w => new ExportWish(w.Id, w.Name, w.Notes, w.Links, w.Amount, w.CreatedAt, w.UpdatedAt)).ToArray()));
        }

        var connections = new List<ExportConnection>();
        var invitations = new List<ExportInvitation>();
        foreach (var candidate in await relationships.FindForExportAsync(id, email, ct))
        {
            var relationship = (await relationships.FindAsync(candidate.Id, ct))?.Relationship;
            if (relationship is null) continue;
            if (relationship.Status == "connected")
            {
                if (relationship.FirstUserId == id && relationship.SecondUserId is { } second)
                    connections.Add(new ExportConnection(second, relationship.SecondEmail));
                else if (relationship.SecondUserId == id && relationship.FirstUserId is { } first)
                    connections.Add(new ExportConnection(first, relationship.FirstEmail));
            }
            else if (relationship.Status == "pending")
            {
                AddInvitation(relationship.FirstToSecond, relationship.FirstEmail, relationship.SecondEmail);
                AddInvitation(relationship.SecondToFirst, relationship.SecondEmail, relationship.FirstEmail);
            }
        }

        void AddInvitation(InvitationSlot? slot, string from, string to)
        {
            if (slot is null) return;
            if (slot.SenderId == id)
                invitations.Add(new ExportInvitation("sent", from, to, slot.CreatedAt));
            else if (email is not null && to == email)
                invitations.Add(new ExportInvitation("received", from, to, slot.CreatedAt));
        }

        var mine = (await reservations.ListForReserverAsync(id, ct))
            .Where(r => r.Type == "reservation" && r.ReserverId == id)
            .OrderBy(r => r.CreatedAt).ThenBy(r => r.Id, StringComparer.Ordinal)
            .Select(r => new ExportReservation(r.ListId, r.WishId, r.Visibility, r.CreatedAt)).ToArray();
        var submitted = (await reports.ListByReporterAsync(id, ct))
            .Where(r => r.Type == "report" && r.ReporterId == id)
            .OrderBy(r => r.CreatedAt).ThenBy(r => r.Id, StringComparer.Ordinal)
            .Select(r => new ExportReport(r.Id, r.SubjectType, r.SubjectId, r.Reason, r.CreatedAt)).ToArray();
        var eventItems = new List<ExportEvent>();
        var currentConnections = email is null
            ? []
            : await sharing.ConnectionsAsync(id, email, ct);
        foreach (var eventId in await events.FindIdsByParticipantAsync(id, ct))
        {
            var current = await events.FindAsync(eventId, ct);
            if (current?.Event.ParticipantIds is null || !current.Event.ParticipantIds.Contains(id)) continue;
            if (!await events.TryFenceAsync(current, ct)) return Results.Conflict();
            var item = current.Event;
            var drawAssignments = new List<ExportDrawAssignment>();
            if (item.Kind == "exchange" && item.Draws is not null &&
                EventEndpoints.CanRead(item, id, currentConnections))
            {
                foreach (var (occurrence, assignments) in item.Draws)
                {
                    if (assignments is null || !ExchangeDraw.IsValid(item.ParticipantIds, assignments)) return Results.Conflict();
                    var recipientId = assignments[id];
                    if ((await users.FindAsync(recipientId, ct))?.User.Status == "active" &&
                        (recipientId == item.OrganizerId ||
                         await EventEndpoints.HasOriginalConnectionAsync(item, recipientId, relationships, ct)))
                        drawAssignments.Add(new ExportDrawAssignment(occurrence, recipientId));
                }
            }
            eventItems.Add(new ExportEvent(item.Id, item.OrganizerId, item.Kind, item.BeneficiaryId,
                item.OrganizerId == id ? item.ParticipantIds : [id], item.Date,
                item.TargetTenThousandths, item.Currency, item.CreatedAt, item.Yearly,
                drawAssignments.OrderBy(draw => draw.Occurrence, StringComparer.Ordinal).ToArray(),
                item.PollHistory?.Options.Select(EventPollEndpoints.DateString).ToArray() ?? [],
                item.PollHistory?.Votes.TryGetValue(id, out var ownVotes) == true
                    ? ownVotes.Select(EventPollEndpoints.DateString).ToArray() : []));
        }
        var pollItems = new List<ExportEventPoll>();
        foreach (var pollId in await polls.FindIdsByParticipantAsync(id, ct))
        {
            var current = await polls.FindAsync(pollId, ct);
            if (current?.Poll.ParticipantIds?.Contains(id) != true) continue;
            if (!EventPollEndpoints.Valid(current.Poll)) return Results.Conflict();
            if (!await polls.TryReplaceAsync(current, current.Poll, ct)) return Results.Conflict();
            var poll = current.Poll;
            pollItems.Add(new ExportEventPoll(poll.Id, poll.OrganizerId,
                poll.OrganizerId == id ? poll.ParticipantIds : [id],
                poll.Options.Select(EventPollEndpoints.DateString).ToArray(),
                poll.TargetTenThousandths, poll.Currency, poll.CreatedAt,
                poll.Votes.TryGetValue(id, out var ownVotes)
                    ? ownVotes.Select(EventPollEndpoints.DateString).ToArray() : []));
        }
        var sharedPurchases = new List<ExportSharedPurchase>();
        foreach (var candidate in await purchases.FindForUserAsync(id, ct))
        {
            var storedPurchase = await purchases.FindAsync(candidate.ListId, candidate.Id, ct);
            var purchase = storedPurchase?.Purchase;
            if (purchase is null || purchase.Id != candidate.Id || purchase.ListId != candidate.ListId ||
                purchase.Type != "sharedPurchase" || purchase.ListOwnerId == id ||
                purchase.Participants is null) continue;
            var isReserver = purchase.ReserverId == id;
            var visible = purchase.Participants.Where(p => isReserver || p.UserId == id).ToArray();
            if (!isReserver && visible.Length == 0) continue;
            if (!await purchases.TryFenceAsync(storedPurchase!, ct)) return Results.Conflict();
            sharedPurchases.Add(new ExportSharedPurchase(purchase.Id, purchase.ListId, purchase.WishId, purchase.ReserverId,
                purchase.Currency, purchase.Settled, purchase.CreatedAt,
                visible.OrderBy(p => p.UserId, StringComparer.Ordinal)
                    .Select(p => new ExportPurchaseParticipant(p.UserId, p.AmountTenThousandths)).ToArray()));
        }
        if ((await users.FindAsync(id, ct))?.User.Status != "active") return OnboardingRequired();

        var profile = stored.User;
        context.Response.Headers.ContentDisposition = "attachment; filename=\"gifto-data.json\"";
        return Results.Ok(new PersonalDataExport(
            1, time.GetUtcNow(),
            new ExportProfile(profile.Id, profile.Email, profile.DisplayName, profile.DefaultCurrency,
                profile.AgeAttestedAt, profile.TermsVersion, profile.PrivacyVersion, profile.CreatedAt),
            owned.OrderBy(l => l.CreatedAt).ThenBy(l => l.Id, StringComparer.Ordinal).ToArray(),
            connections.OrderBy(c => c.Id, StringComparer.Ordinal).ToArray(),
            invitations.OrderBy(i => i.CreatedAt).ThenBy(i => i.FromEmail, StringComparer.Ordinal).ToArray(),
            mine, submitted,
            sharedPurchases.OrderBy(p => p.CreatedAt).ThenBy(p => p.Id, StringComparer.Ordinal).ToArray(),
            eventItems.OrderBy(e => e.Date).ThenBy(e => e.Id, StringComparer.Ordinal).ToArray(),
            pollItems.OrderBy(p => p.Id, StringComparer.Ordinal).ToArray()));
    }

    private static IResult OnboardingRequired() => Results.Problem(statusCode: 403,
        extensions: new Dictionary<string, object?> { ["code"] = "onboarding_required" });
}

internal sealed record PersonalDataExport([property: JsonNumberHandling(JsonNumberHandling.Strict)] int FormatVersion, DateTimeOffset ExportedAt, ExportProfile Profile,
    IReadOnlyList<ExportList> Lists, IReadOnlyList<ExportConnection> Connections,
    IReadOnlyList<ExportInvitation> Invitations, IReadOnlyList<ExportReservation> Reservations,
    IReadOnlyList<ExportReport> Reports, IReadOnlyList<ExportSharedPurchase> SharedPurchases, IReadOnlyList<ExportEvent> Events,
    IReadOnlyList<ExportEventPoll> EventPolls);
internal sealed record ExportProfile(string Id, string? Email, string? DisplayName, string? DefaultCurrency,
    DateTimeOffset AgeAttestedAt, string TermsVersion, string PrivacyVersion, DateTimeOffset CreatedAt);
internal sealed record ExportList(string Id, string Name, DateTimeOffset CreatedAt, DateTimeOffset UpdatedAt,
    IReadOnlyList<string> SharedWith, IReadOnlyList<ExportWish> Wishes);
internal sealed record ExportWish(string Id, string Name, string? Notes, IReadOnlyList<string>? Links,
    WishAmount? Amount, DateTimeOffset CreatedAt, DateTimeOffset UpdatedAt);
internal sealed record ExportConnection(string Id, string Email);
internal sealed record ExportInvitation(string Direction, string FromEmail, string ToEmail, DateTimeOffset CreatedAt);
internal sealed record ExportReservation(string ListId, string WishId, string Visibility, DateTimeOffset CreatedAt);
internal sealed record ExportReport(string Id, string SubjectType, string SubjectId, string Reason, DateTimeOffset CreatedAt);
internal sealed record ExportEvent(string Id, string OrganizerId, string Kind, string? BeneficiaryId,
    IReadOnlyList<string> ParticipantIds, DateOnly Date,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths,
    string Currency, DateTimeOffset CreatedAt, bool Yearly, IReadOnlyList<ExportDrawAssignment> DrawAssignments,
    IReadOnlyList<string> PollOptions, IReadOnlyList<string> MyPollVotes);
internal sealed record ExportEventPoll(string Id, string OrganizerId, IReadOnlyList<string> ParticipantIds,
    IReadOnlyList<string> Options,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TargetTenThousandths,
    string Currency, DateTimeOffset CreatedAt, IReadOnlyList<string> MyVotes);
internal sealed record ExportDrawAssignment(string Occurrence, string RecipientId);
internal sealed record ExportSharedPurchase(string Id, string ListId, string WishId, string ReserverId, string Currency,
    bool Settled, DateTimeOffset CreatedAt, IReadOnlyList<ExportPurchaseParticipant> Participants);
internal sealed record ExportPurchaseParticipant(string UserId,
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long AmountTenThousandths);
