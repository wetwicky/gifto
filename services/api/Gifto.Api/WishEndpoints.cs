using System.Security.Claims;
using System.ComponentModel;
using System.Text.Json;
using System.Text.Json.Serialization;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// GET /v1/lists/{listId} and POST/PATCH/DELETE /v1/lists/{listId}/wishes
/// List owner wish routes: the list owner reads their list with its wishes,
/// adds wishes, edits them, and removes them (blindly releasing any reservation).
/// </summary>
internal static class WishEndpoints
{
    private const int MaxWishesPerList = 200;

    public static void MapWishes(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/v1/lists/{listId}", GetDetailAsync)
            .WithName("getList")
            .WithTags("lists")
            .WithDescription("A wishlist I own or that a connection shared with me, with wishes oldest first. No reservation or grant identities.")
            .Produces<ListDetail>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound);

        endpoints.MapPost("/v1/lists/{listId}/wishes", PostAsync)
            .WithName("createWish")
            .WithTags("lists")
            .WithDescription("Add a wish to a wishlist I own.")
            .Accepts<WishRequest>("application/json")
            .Produces<Wish>(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status409Conflict);

        endpoints.MapPatch("/v1/lists/{listId}/wishes/{wishId}", PatchAsync)
            .WithName("updateWish")
            .WithTags("lists")
            .WithDescription("Change the name, notes and links of a wish on a wishlist I own.")
            .Accepts<WishRequest>("application/json")
            .Produces<Wish>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status412PreconditionFailed)
            .Produces(StatusCodes.Status428PreconditionRequired);

        endpoints.MapDelete("/v1/lists/{listId}/wishes/{wishId}", DeleteAsync)
            .WithName("deleteWish")
            .WithTags("lists")
            .WithDescription("Remove a wish from a wishlist I own. A reservation on it is released.")
            .Produces(StatusCodes.Status204NoContent)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status412PreconditionFailed);
    }

    private static async Task<IResult> GetDetailAsync(
        string listId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListStore lists,
        IWishStore wishes,
        ListSharingService sharing,
        CancellationToken cancellationToken)
    {
        var caller = await CallerAsync(user, users, cancellationToken);
        if (caller.Refusal is not null)
        {
            return caller.Refusal;
        }

        var owned = await FindOwnedListAsync(listId, caller.UserId!, lists, cancellationToken);
        if (owned is null)
        {
            var candidate = Guid.TryParse(listId, out var parsedId)
                ? await lists.FindAsync(parsedId.ToString("D"), cancellationToken) : null;
            if (candidate is null || candidate.List.Type != "list" || candidate.List.Status != "active"
                || !candidate.List.Grants.Contains(caller.UserId!))
            {
                return ListNotFound();
            }

            var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, cancellationToken);
            // Do not disclose whether an inaccessible list exists.
            if (refusal is null)
            {
                var connections = await sharing.ConnectionsAsync(id!, email!, cancellationToken);
                owned = await sharing.ReadableAsync(listId, id!, connections, cancellationToken);
            }
        }
        if (owned is null)
        {
            return ListNotFound();
        }

        var storedWishes = await wishes.ListAsync(owned.List.Id, cancellationToken);
        var ordered = storedWishes
            .Select(stored => stored.Wish)
            .OrderBy(wish => wish.CreatedAt)
            .ThenBy(wish => wish.Id, StringComparer.Ordinal)
            .ToList();

        var projected = ordered.Select(Project).ToList();
        if (owned.List.OwnerId != caller.UserId && !await sharing.FenceAsync(owned, cancellationToken))
        {
            return ListNotFound();
        }
        var listETag = ListETag.For(owned.List.Id, owned.List.Name, owned.List.UpdatedAt);
        var detailETag = ListDetailETag.For(
            owned.List.Id,
            owned.List.Name,
            owned.List.UpdatedAt,
            ordered.Select(w => new ListDetailWishProjection(w.Id, w.Name, w.Notes, w.UpdatedAt, w.Links, w.Amount)));

        context.Response.Headers.ETag = detailETag;
        context.Response.Headers.CacheControl = "no-store";
        return Results.Ok(new ListDetail(
            owned.List.Id,
            owned.List.Name,
            owned.List.CreatedAt,
            owned.List.UpdatedAt,
            listETag,
            projected));
    }

    private static async Task<IResult> PostAsync(
        string listId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListStore lists,
        IWishStore wishes,
        TimeProvider time,
        CancellationToken cancellationToken)
    {
        var caller = await CallerAsync(user, users, cancellationToken);
        if (caller.Refusal is not null)
        {
            return caller.Refusal;
        }

        var parsed = await ReadAndValidateBodyAsync(context.Request, cancellationToken);
        if (parsed.Refusal is not null)
        {
            return parsed.Refusal;
        }

        var owned = await FindOwnedListAsync(listId, caller.UserId!, lists, cancellationToken);
        if (owned is null)
        {
            return ListNotFound();
        }

        if (await wishes.CountAsync(owned.List.Id, cancellationToken) >= MaxWishesPerList)
        {
            return Problem(StatusCodes.Status409Conflict, "wish_limit_reached", "This list already has 200 wishes.");
        }

        var amount = await ResolveAmountAsync(parsed.Amount, null, caller.UserId!, users, cancellationToken);
        if (parsed.Amount is not null && amount is null)
        {
            return ValidationError("amount", "currency_required", "Choose a supported currency.");
        }

        var now = time.GetUtcNow();
        var wishId = Guid.NewGuid().ToString("D");
        var created = await wishes.CreateAsync(
            new WishDocument(wishId, owned.List.Id, "wish", parsed.Name!, parsed.Notes, now, now, parsed.Links ?? [], amount),
            cancellationToken);

        var dto = Project(created.Wish);
        context.Response.Headers.ETag = dto.ETag;
        return Results.Created($"/v1/lists/{owned.List.Id}/wishes/{wishId}", dto);
    }

    private static async Task<IResult> PatchAsync(
        string listId,
        string wishId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListStore lists,
        IWishStore wishes,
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
            return Problem(
                StatusCodes.Status428PreconditionRequired,
                "precondition_required",
                "Send the etag of the wish in If-Match.");
        }

        var parsed = await ReadAndValidateBodyAsync(context.Request, cancellationToken);
        if (parsed.Refusal is not null)
        {
            return parsed.Refusal;
        }

        var owned = await FindOwnedListAsync(listId, caller.UserId!, lists, cancellationToken);
        if (owned is null)
        {
            return ListNotFound();
        }

        if (!Guid.TryParse(wishId, out var parsedWishId))
        {
            return WishNotFound();
        }

        var canonicalWishId = parsedWishId.ToString("D");
        var stored = await wishes.FindAsync(owned.List.Id, canonicalWishId, cancellationToken);
        if (stored is null || stored.Wish.Type != "wish")
        {
            return WishNotFound();
        }

        if (!string.Equals(ifMatch.Trim(), ETagOf(stored.Wish), StringComparison.Ordinal))
        {
            return PreconditionFailed();
        }

        var amount = parsed.HasAmount
            ? await ResolveAmountAsync(parsed.Amount, stored.Wish.Amount, caller.UserId!, users, cancellationToken)
            : stored.Wish.Amount;
        if (parsed.Amount is not null && amount is null)
        {
            return ValidationError("amount", "currency_required", "Choose a supported currency.");
        }

        var updated = stored.Wish with
        {
            Name = parsed.Name!,
            Notes = parsed.Notes,
            Links = parsed.Links ?? stored.Wish.Links ?? [],
            Amount = amount,
            UpdatedAt = time.GetUtcNow(),
        };

        var outcome = await wishes.TryReplaceAsync(updated, stored.ETag, cancellationToken);
        if (outcome.NotFound)
        {
            return WishNotFound();
        }

        if (outcome.Wish is null)
        {
            return PreconditionFailed();
        }

        var dto = Project(outcome.Wish.Wish);
        context.Response.Headers.ETag = dto.ETag;
        return Results.Ok(dto);
    }

    private static async Task<IResult> DeleteAsync(
        string listId,
        string wishId,
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        IListStore lists,
        IWishStore wishes,
        CancellationToken cancellationToken)
    {
        var caller = await CallerAsync(user, users, cancellationToken);
        if (caller.Refusal is not null)
        {
            return caller.Refusal;
        }

        var owned = await FindOwnedListAsync(listId, caller.UserId!, lists, cancellationToken);
        if (owned is null)
        {
            return ListNotFound();
        }

        if (!Guid.TryParse(wishId, out var parsedWishId))
        {
            return WishNotFound();
        }

        var canonicalWishId = parsedWishId.ToString("D");
        var stored = await wishes.FindAsync(owned.List.Id, canonicalWishId, cancellationToken);
        if (stored is null || stored.Wish.Type != "wish")
        {
            return WishNotFound();
        }

        var ifMatch = context.Request.Headers.IfMatch.ToString();
        if (!string.IsNullOrWhiteSpace(ifMatch)
            && !string.Equals(ifMatch.Trim(), ETagOf(stored.Wish), StringComparison.Ordinal))
        {
            return PreconditionFailed();
        }

        var deleted = await wishes.DeleteWithReservationAsync(owned.List.Id, canonicalWishId, cancellationToken);
        return deleted ? Results.NoContent() : WishNotFound();
    }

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

    private static async Task<StoredList?> FindOwnedListAsync(
        string listId,
        string userId,
        IListStore lists,
        CancellationToken cancellationToken)
    {
        if (!Guid.TryParse(listId, out var parsed))
        {
            return null;
        }

        var id = parsed.ToString("D");
        var stored = await lists.FindAsync(id, cancellationToken);
        if (stored is null
            || stored.List.OwnerId != userId
            || stored.List.Type != "list"
            || stored.List.Status != "active")
        {
            return null;
        }

        return stored;
    }

    private sealed record AmountInput(long TenThousandths, string? Currency);
    private sealed record ParsedWish(string? Name = null, string? Notes = null, IReadOnlyList<string>? Links = null,
        bool HasAmount = false, AmountInput? Amount = null, IResult? Refusal = null);

    private static async Task<WishAmount?> ResolveAmountAsync(
        AmountInput? input, WishAmount? existing, string userId, IUserStore users, CancellationToken cancellationToken)
    {
        if (input is null)
        {
            return null;
        }

        var currency = input.Currency ?? existing?.Currency
            ?? (await users.FindAsync(userId, cancellationToken))?.User.DefaultCurrency;
        return CurrencyCodes.IsSupported(currency) ? new WishAmount(input.TenThousandths, currency!) : null;
    }

    private static async Task<ParsedWish> ReadAndValidateBodyAsync(
        HttpRequest request,
        CancellationToken cancellationToken)
    {
        JsonDocument body;
        try
        {
            body = await JsonDocument.ParseAsync(request.Body, cancellationToken: cancellationToken);
        }
        catch (JsonException)
        {
            return new(Refusal: ValidationError("name", "required", "The wish name is not valid."));
        }

        using (body)
        {
            if (body.RootElement.ValueKind != JsonValueKind.Object)
            {
                return new(Refusal: ValidationError("name", "required", "The wish name is not valid."));
            }

            string? rawName = body.RootElement.TryGetProperty("name", out var nameProp)
                && nameProp.ValueKind == JsonValueKind.String
                ? nameProp.GetString()
                : null;

            var nameResult = WishName.Normalize(rawName);
            if (!nameResult.IsValid)
            {
                return new(Refusal: ValidationError("name", nameResult.Reason, "The wish name is not valid."));
            }

            JsonElement? rawNotes = body.RootElement.TryGetProperty("notes", out var notesProp)
                ? notesProp
                : null;

            var notesResult = WishNotes.Normalize(rawNotes);
            if (!notesResult.IsValid)
            {
                return new(Refusal: ValidationError("notes", notesResult.Reason, "The wish notes are not valid."));
            }

            List<string>? links = null;
            if (body.RootElement.TryGetProperty("links", out var linksProp)
                && linksProp.ValueKind != JsonValueKind.Null)
            {
                if (linksProp.ValueKind != JsonValueKind.Array)
                {
                    return new(Refusal: ValidationError("links", "invalid", "The wish links are not valid."));
                }

                links = [];
                foreach (var item in linksProp.EnumerateArray())
                {
                    var value = item.ValueKind == JsonValueKind.String ? item.GetString()?.Trim() : null;
                    if (string.IsNullOrEmpty(value)
                        || !Uri.TryCreate(value, UriKind.Absolute, out var uri)
                        || (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps))
                    {
                        return new(Refusal: ValidationError("links", "invalid", "The wish links are not valid."));
                    }

                    links.Add(value);
                }
            }

            var hasAmount = body.RootElement.TryGetProperty("amount", out var amountProp);
            AmountInput? amount = null;
            if (hasAmount && amountProp.ValueKind != JsonValueKind.Null)
            {
                if (amountProp.ValueKind != JsonValueKind.Object
                    || !amountProp.TryGetProperty("tenThousandths", out var units)
                    || units.ValueKind != JsonValueKind.Number
                    || !units.TryGetInt64(out var tenThousandths)
                    || tenThousandths < 0 || tenThousandths > WishAmount.MaxTenThousandths)
                {
                    return new(Refusal: ValidationError("amount", "invalid", "The wish amount is not valid."));
                }

                string? currency = null;
                if (amountProp.TryGetProperty("currency", out var currencyProp) && currencyProp.ValueKind != JsonValueKind.Null)
                {
                    currency = currencyProp.ValueKind == JsonValueKind.String
                        ? currencyProp.GetString()?.Trim().ToUpperInvariant() : null;
                    if (!CurrencyCodes.IsSupported(currency))
                    {
                        return new(Refusal: ValidationError("amount", "invalid_currency", "Choose a supported currency."));
                    }
                }

                amount = new AmountInput(tenThousandths, currency);
            }

            return new(nameResult.Value!, notesResult.Value, links, hasAmount, amount);
        }
    }

    private static string ETagOf(WishDocument wish) =>
        WishETag.For(wish.Id, wish.Name, wish.Notes, wish.UpdatedAt, wish.Links, wish.Amount);

    private static Wish Project(WishDocument wish) =>
        new(wish.Id, wish.Name, wish.Notes, wish.CreatedAt, wish.UpdatedAt, ETagOf(wish), wish.Links ?? [], wish.Amount);

    private static IResult ValidationError(string field, string? reason, string detail) =>
        Results.Problem(
            statusCode: StatusCodes.Status400BadRequest,
            detail: detail,
            extensions: new Dictionary<string, object?>
            {
                ["code"] = "validation_error",
                ["field"] = field,
                ["reason"] = reason,
            });

    private static IResult ListNotFound() =>
        Problem(StatusCodes.Status404NotFound, "not_found", "No such list.");

    private static IResult WishNotFound() =>
        Problem(StatusCodes.Status404NotFound, "not_found", "No such wish.");

    private static IResult PreconditionFailed() =>
        Problem(StatusCodes.Status412PreconditionFailed, "precondition_failed", "The wish changed since it was read. Read it again.");

    private static IResult Problem(int status, string code, string detail) =>
        Results.Problem(
            statusCode: status,
            detail: detail,
            extensions: new Dictionary<string, object?> { ["code"] = code });
}

internal sealed record WishAmountRequest(
    [property: JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TenThousandths,
    string? Currency = null);
internal sealed record WishRequest(string Name, string? Notes = null, IReadOnlyList<string>? Links = null, WishAmountRequest? Amount = null);

internal sealed record Wish(
    string Id,
    string Name,
    string? Notes,
    DateTimeOffset CreatedAt,
    DateTimeOffset UpdatedAt,
    [property: JsonPropertyName("etag")] string ETag,
    IReadOnlyList<string> Links,
    WishAmount? Amount = null);

internal sealed record ListDetail(
    string Id,
    string Name,
    DateTimeOffset CreatedAt,
    DateTimeOffset UpdatedAt,
    [property: JsonPropertyName("etag")] string ETag,
    IReadOnlyList<Wish> Wishes);
