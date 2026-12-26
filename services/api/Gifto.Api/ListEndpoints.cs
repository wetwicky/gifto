using System.Security.Claims;
using System.Text.Json;
using System.Text.Json.Serialization;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// GET and POST /v1/lists and PATCH /v1/lists/{listId} (US-GFT-14): the
/// signed-in person lists, creates and renames their wishlists.
/// </summary>
internal static class ListEndpoints
{
    private const int MaxListsPerOwner = 50;

    public static void MapLists(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/v1/lists", GetAsync)
            .WithName("listMyLists")
            .WithTags("lists")
            .WithDescription("The signed-in person's active wishlists, oldest first.")
            .Produces<ListCollection>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden);

        endpoints.MapPost("/v1/lists", PostAsync)
            .WithName("createList")
            .WithTags("lists")
            .WithDescription("Create a wishlist.")
            .Accepts<ListNameRequest>("application/json")
            .Produces<ListSummary>(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status409Conflict);

        endpoints.MapPatch("/v1/lists/{listId}", PatchAsync)
            .WithName("renameList")
            .WithTags("lists")
            .WithDescription("Rename a wishlist I own.")
            .Accepts<ListNameRequest>("application/json")
            .Produces<ListSummary>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status412PreconditionFailed)
            .Produces(StatusCodes.Status428PreconditionRequired);

        endpoints.MapDelete("/v1/lists/{listId}", DeleteAsync)
            .WithName("deleteList")
            .WithTags("lists")
            .WithDescription("Delete a wishlist I own, with its wishes. Reservations on those wishes are released.")
            .Produces(StatusCodes.Status204NoContent)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status412PreconditionFailed);
    }

    private static async Task<IResult> GetAsync(
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListStore lists,
        CancellationToken cancellationToken)
    {
        var caller = await CallerAsync(user, users, cancellationToken);
        if (caller.Refusal is not null)
        {
            return caller.Refusal;
        }

        var owned = await lists.ListActiveByOwnerAsync(caller.UserId!, cancellationToken);
        var items = owned
            .Select(stored => stored.List)
            .OrderBy(list => list.CreatedAt)
            .ThenBy(list => list.Id, StringComparer.Ordinal)
            .Select(Summary)
            .ToList();

        context.Response.Headers.CacheControl = "no-store";
        return Results.Ok(new ListCollection(items));
    }

    private static async Task<IResult> PostAsync(
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListStore lists,
        TimeProvider time,
        CancellationToken cancellationToken)
    {
        var caller = await CallerAsync(user, users, cancellationToken);
        if (caller.Refusal is not null)
        {
            return caller.Refusal;
        }

        var name = ListName.Normalize(await ReadNameAsync(context.Request, cancellationToken));
        if (!name.IsValid)
        {
            return InvalidName(name.Reason);
        }

        if (await lists.CountActiveByOwnerAsync(caller.UserId!, cancellationToken) >= MaxListsPerOwner)
        {
            return Problem(StatusCodes.Status409Conflict, "list_limit_reached", "This account already has 50 lists.");
        }

        var now = time.GetUtcNow();
        var id = Guid.NewGuid().ToString("D");
        var created = await lists.CreateAsync(
            new ListDocument(id, id, "list", caller.UserId!, name.Value!, [], "active", now, now),
            cancellationToken);

        var summary = Summary(created.List);
        context.Response.Headers.ETag = summary.ETag;
        return Results.Created($"/v1/lists/{id}", summary);
    }

    private static async Task<IResult> PatchAsync(
        string listId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListStore lists,
        TimeProvider time,
        CancellationToken cancellationToken)
    {
        var caller = await CallerAsync(user, users, cancellationToken);
        if (caller.Refusal is not null)
        {
            return caller.Refusal;
        }

        var ifMatch = context.Request.Headers.IfMatch.ToString();
        if (string.IsNullOrWhiteSpace(ifMatch))
        {
            return Problem(StatusCodes.Status428PreconditionRequired, "precondition_required", "Send the etag of the list in If-Match.");
        }

        var name = ListName.Normalize(await ReadNameAsync(context.Request, cancellationToken));
        if (!name.IsValid)
        {
            return InvalidName(name.Reason);
        }

        if (!Guid.TryParse(listId, out var parsed))
        {
            return NotFound();
        }

        var id = parsed.ToString("D");
        var stored = await lists.FindAsync(id, cancellationToken);
        if (stored is null
            || stored.List.OwnerId != caller.UserId
            || stored.List.Type != "list"
            || stored.List.Status != "active")
        {
            return NotFound();
        }

        if (!string.Equals(ifMatch.Trim(), ETagOf(stored.List), StringComparison.Ordinal))
        {
            return PreconditionFailed();
        }

        var renamed = stored.List with { Name = name.Value!, UpdatedAt = time.GetUtcNow() };
        var outcome = await lists.TryReplaceAsync(renamed, stored.ETag, cancellationToken);
        if (outcome.NotFound)
        {
            return NotFound();
        }

        if (outcome.List is null)
        {
            return PreconditionFailed();
        }

        var summary = Summary(outcome.List.List);
        context.Response.Headers.ETag = summary.ETag;
        return Results.Ok(summary);
    }

    private static async Task<IResult> DeleteAsync(
        string listId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListDeletionService deletion,
        CancellationToken cancellationToken)
    {
        var caller = await CallerAsync(user, users, cancellationToken);
        if (caller.Refusal is not null)
        {
            return caller.Refusal;
        }

        var ifMatch = context.Request.Headers.IfMatch.ToString();
        return await deletion.DeleteAsync(listId, caller.UserId!, ifMatch, cancellationToken) switch
        {
            ListDeletionResult.Deleted => Results.NoContent(),
            ListDeletionResult.NotFound => NotFound(),
            ListDeletionResult.PreconditionFailed => PreconditionFailed(),
            _ => throw new InvalidOperationException("Unexpected list deletion outcome."),
        };
    }

    /// <summary>The caller's userId, or the refusal to send: 401 without a subject, 403 without an active profile.</summary>
    private static async Task<(string? UserId, IResult? Refusal)> CallerAsync(
        ClaimsPrincipal user,
        IUserStore users,
        CancellationToken cancellationToken)
    {
        var authUid = user.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(authUid))
        {
            return (null, Results.Unauthorized());
        }

        var userId = UserIds.ForAuthUid(authUid);
        var profile = await users.FindAsync(userId, cancellationToken);
        if (profile is null || profile.User.Status != "active")
        {
            return (null, Problem(StatusCodes.Status403Forbidden, "onboarding_required", "Finish creating the gifto profile first."));
        }

        return (userId, null);
    }

    /// <summary>The raw name, or null when the body is not JSON or name is missing, null or not a string.</summary>
    private static async Task<string?> ReadNameAsync(HttpRequest request, CancellationToken cancellationToken)
    {
        try
        {
            using var body = await JsonDocument.ParseAsync(request.Body, cancellationToken: cancellationToken);
            return body.RootElement.ValueKind == JsonValueKind.Object
                && body.RootElement.TryGetProperty("name", out var name)
                && name.ValueKind == JsonValueKind.String
                ? name.GetString()
                : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private static string ETagOf(ListDocument list) => ListETag.For(list.Id, list.Name, list.UpdatedAt);

    private static ListSummary Summary(ListDocument list) =>
        new(list.Id, list.Name, list.CreatedAt, list.UpdatedAt, ETagOf(list));

    private static IResult InvalidName(string? reason) =>
        Results.Problem(
            statusCode: StatusCodes.Status400BadRequest,
            detail: "The list name is not valid.",
            extensions: new Dictionary<string, object?> { ["code"] = "validation_error", ["reason"] = reason });

    private static IResult NotFound() =>
        Problem(StatusCodes.Status404NotFound, "not_found", "No such list.");

    private static IResult PreconditionFailed() =>
        Problem(StatusCodes.Status412PreconditionFailed, "precondition_failed", "The list changed since it was read. Read it again.");

    private static IResult Problem(int status, string code, string detail) =>
        Results.Problem(
            statusCode: status,
            detail: detail,
            extensions: new Dictionary<string, object?> { ["code"] = code });
}

internal sealed record ListNameRequest(string Name);

internal sealed record ListSummary(
    string Id,
    string Name,
    DateTimeOffset CreatedAt,
    DateTimeOffset UpdatedAt,
    [property: JsonPropertyName("etag")] string ETag);

internal sealed record ListCollection(IReadOnlyList<ListSummary> Items);
