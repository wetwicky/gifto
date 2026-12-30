using System.Net.Mail;
using System.Security.Claims;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class InvitationEndpoints
{
    public static void MapInvitations(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/v1/invitations", SendAsync)
            .WithName("sendInvitation")
            .WithTags("invitations")
            .WithSummary("Send a connection invitation")
            .WithDescription("Invite an email address to connect.")
            .Produces(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status409Conflict);

        endpoints.MapGet("/v1/invitations", GetAsync)
            .WithName("getInvitations")
            .WithTags("invitations")
            .WithSummary("View received invitations")
            .WithDescription("Pending invitations to the signed-in person's verified email.")
            .Produces<InvitationCollection>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden);
    }

    private static async Task<IResult> SendAsync(
        InvitationRequest request, HttpContext context, ClaimsPrincipal user, IUserStore users,
        RelationshipService relationships, CancellationToken cancellationToken)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (callerId, senderEmail, refusal) = await CallerAsync(user, users, cancellationToken);
        if (refusal is not null)
        {
            return refusal;
        }

        var recipientEmail = NormalizeEmail(request.Email);
        if (recipientEmail is null || recipientEmail == senderEmail)
        {
            return Problem(StatusCodes.Status400BadRequest, "invalid_email", "Enter another valid email address.");
        }

        var outcome = await relationships.InviteAsync(callerId!, senderEmail!, recipientEmail, cancellationToken);
        return outcome switch
        {
            InvitationOutcome.Created => Results.StatusCode(StatusCodes.Status201Created),
            InvitationOutcome.AlreadyPending => Results.Ok(),
            InvitationOutcome.AlreadyConnected => Problem(StatusCodes.Status409Conflict, "already_connected", "You are already connected."),
            _ => Problem(StatusCodes.Status409Conflict, "relationship_unavailable", "This relationship cannot be updated."),
        };
    }

    private static async Task<IResult> GetAsync(
        HttpContext context, ClaimsPrincipal user, IUserStore users,
        RelationshipService relationships, CancellationToken cancellationToken)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (_, email, refusal) = await CallerAsync(user, users, cancellationToken);
        if (refusal is not null)
        {
            return refusal;
        }

        var incoming = await relationships.InboundAsync(email!, cancellationToken);
        var items = new List<InboundInvitation>();
        foreach (var invitation in incoming)
        {
            // Only resolve profiles after selecting the recipient's incoming slots.
            var profile = await users.FindAsync(invitation.SenderId, cancellationToken);
            if (profile?.User.Status != "active")
            {
                continue;
            }

            var name = profile.User.DisplayName;
            items.Add(new InboundInvitation(invitation.FromEmail, invitation.CreatedAt,
                string.IsNullOrWhiteSpace(name) ? null : name));
        }

        return Results.Ok(new InvitationCollection(items));
    }

    private static async Task<(string? Id, string? Email, IResult? Refusal)> CallerAsync(
        ClaimsPrincipal user, IUserStore users, CancellationToken cancellationToken)
    {
        var authUid = user.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(authUid))
        {
            return (null, null, Results.Unauthorized());
        }

        var id = UserIds.ForAuthUid(authUid);
        var profile = await users.FindAsync(id, cancellationToken);
        if (profile?.User.Status != "active")
        {
            return (null, null, Problem(StatusCodes.Status403Forbidden, "onboarding_required", "Finish creating your profile first."));
        }

        var verified = string.Equals(user.FindFirstValue("email_verified"), "true", StringComparison.OrdinalIgnoreCase);
        var email = verified ? NormalizeEmail(user.FindFirstValue("email")) : null;
        if (email is null)
        {
            return (null, null, Problem(StatusCodes.Status403Forbidden, "email_unverified", "Verify your email first."));
        }

        return (id, email, null);
    }

    private static string? NormalizeEmail(string? value)
    {
        var email = value?.Trim().ToLowerInvariant();
        if (string.IsNullOrEmpty(email) || email.Length > 254 || email.Any(char.IsWhiteSpace) ||
            !MailAddress.TryCreate(email, out var address) ||
            !string.Equals(email, address.Address, StringComparison.Ordinal) ||
            !email.Contains('@', StringComparison.Ordinal))
        {
            return null;
        }

        return email;
    }

    private static IResult Problem(int status, string code, string detail) =>
        Results.Problem(statusCode: status, detail: detail, extensions: new Dictionary<string, object?> { ["code"] = code });
}

internal sealed record InvitationRequest(string? Email);
internal sealed record InvitationCollection(IReadOnlyList<InboundInvitation> Items);
internal sealed record InboundInvitation(string FromEmail, DateTimeOffset CreatedAt, string? FromDisplayName);
