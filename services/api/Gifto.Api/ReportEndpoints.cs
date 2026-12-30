using System.Security.Claims;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class ReportEndpoints
{
    public static void MapReports(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/v1/reports", CreateAsync)
            .WithName("createReport")
            .WithTags("reports")
            .WithDescription("Report a visible list, its owner, a connection, or an incoming inviter for review.")
            .Produces(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound);
    }

    private static async Task<IResult> CreateAsync(
        ReportRequest request, HttpContext context, ClaimsPrincipal user, IUserStore users,
        ListSharingService sharing, RelationshipService relationships, IReportStore reports,
        TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (callerId, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }

        var reason = request.Reason?.Trim();
        if (string.IsNullOrWhiteSpace(reason) || reason.Length > 500 ||
            string.IsNullOrWhiteSpace(request.TargetId) || request.TargetId.Length > 128 ||
            request.TargetKind is not ("list" or "listOwner" or "connection" or "inviter"))
        {
            return Results.BadRequest();
        }

        string? subjectId = null;
        var subjectType = request.TargetKind == "list" ? "list" : "user";
        if (request.TargetKind is "list" or "listOwner")
        {
            var connections = await sharing.ConnectionsAsync(callerId!, email!, ct);
            var list = await sharing.ReadableAsync(request.TargetId, callerId!, connections, ct);
            if (list is not null && list.List.OwnerId != callerId && await sharing.FenceAsync(list, ct))
            {
                subjectId = request.TargetKind == "list" ? list.List.Id : list.List.OwnerId;
            }
        }
        else if (request.TargetKind == "connection")
        {
            var connections = await sharing.ConnectionsAsync(callerId!, email!, ct);
            subjectId = connections.FirstOrDefault(c => c.Id == request.TargetId)?.Id;
        }
        else
        {
            var incoming = await relationships.InboundAsync(email!, ct);
            var matches = incoming.Where(i => i.InvitationId == request.TargetId).Take(2).ToList();
            if (matches.Count == 1 && (await users.FindAsync(matches[0].SenderId, ct))?.User.Status == "active")
            {
                subjectId = matches[0].SenderId;
            }
        }

        if (subjectId is null || (subjectType == "user" && subjectId == callerId))
        {
            return Results.NotFound();
        }

        await reports.CreateAsync(new ReportDocument(
            Guid.NewGuid().ToString("D"), "report", callerId!, subjectType, subjectId,
            reason, "pending", time.GetUtcNow()), ct);
        return Results.StatusCode(StatusCodes.Status201Created);
    }
}

internal sealed record ReportRequest(string? TargetKind, string? TargetId, string? Reason);
