using System.Security.Claims;
using System.Globalization;
using System.Text.Json;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// GET and PATCH /v1/me: the signed-in person reads their gifto
/// profile and sets the display name others will see.
/// </summary>
internal static class MeEndpoints
{
    private static readonly HashSet<string> SupportedCurrencies = CultureInfo
        .GetCultures(CultureTypes.SpecificCultures)
        .Select(culture => new RegionInfo(culture.Name).ISOCurrencySymbol)
        .Where(code => code != "XXX")
        .ToHashSet(StringComparer.Ordinal);

    public static void MapMe(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/v1/me", GetAsync)
            .WithName("getMe")
            .WithTags("profile")
            .WithDescription("The signed-in person's gifto profile.")
            .Produces<MeResponse>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden);

        endpoints.MapPatch("/v1/me", PatchAsync)
            .WithName("updateMe")
            .WithTags("profile")
            .WithDescription("Change the signed-in person's display name.")
            .Accepts<UpdateMeRequest>("application/json")
            .Produces<MeResponse>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status412PreconditionFailed)
            .Produces(StatusCodes.Status428PreconditionRequired);

        endpoints.MapPut("/v1/me/currency", PutCurrencyAsync)
            .WithName("updateDefaultCurrency")
            .WithTags("profile")
            .WithDescription("Change the signed-in person's default currency.")
            .Accepts<UpdateCurrencyRequest>("application/json")
            .Produces<MeResponse>(StatusCodes.Status200OK)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status412PreconditionFailed)
            .Produces(StatusCodes.Status428PreconditionRequired);
    }

    private static async Task<IResult> PutCurrencyAsync(
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        CancellationToken cancellationToken)
    {
        var authUid = user.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(authUid))
        {
            return Results.Unauthorized();
        }

        var ifMatch = context.Request.Headers.IfMatch.ToString();
        if (string.IsNullOrWhiteSpace(ifMatch))
        {
            return Problem(StatusCodes.Status428PreconditionRequired, "precondition_required", "Send the ETag of the profile in If-Match.");
        }

        var currency = (await ReadCurrencyAsync(context.Request, cancellationToken))?.Trim().ToUpperInvariant();
        if (currency is null || !SupportedCurrencies.Contains(currency))
        {
            return Problem(StatusCodes.Status400BadRequest, "invalid_currency", "Enter a supported currency code.");
        }

        var stored = await users.FindAsync(UserIds.ForAuthUid(authUid), cancellationToken);
        if (!IsActive(stored))
        {
            return OnboardingRequired();
        }

        if (!string.Equals(ifMatch.Trim(), stored!.ETag, StringComparison.Ordinal))
        {
            return PreconditionFailed();
        }

        var replaced = await users.TryReplaceAsync(stored.User with { DefaultCurrency = currency }, stored.ETag, cancellationToken);
        return replaced is null ? PreconditionFailed() : Profile(context, replaced);
    }

    private static async Task<string?> ReadCurrencyAsync(HttpRequest request, CancellationToken cancellationToken)
    {
        try
        {
            using var body = await JsonDocument.ParseAsync(request.Body, cancellationToken: cancellationToken);
            return body.RootElement.ValueKind == JsonValueKind.Object
                && body.RootElement.TryGetProperty("currency", out var value)
                && value.ValueKind == JsonValueKind.String
                ? value.GetString()
                : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private static async Task<IResult> GetAsync(
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        CancellationToken cancellationToken)
    {
        var authUid = user.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(authUid))
        {
            return Results.Unauthorized();
        }

        var stored = await users.FindAsync(UserIds.ForAuthUid(authUid), cancellationToken);
        if (!IsActive(stored))
        {
            return OnboardingRequired();
        }

        return Profile(context, stored!);
    }

    private static async Task<IResult> PatchAsync(
        HttpContext context,
        ClaimsPrincipal user,
        IUserStore users,
        CancellationToken cancellationToken)
    {
        var authUid = user.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(authUid))
        {
            return Results.Unauthorized();
        }

        var ifMatch = context.Request.Headers.IfMatch.ToString();
        if (string.IsNullOrWhiteSpace(ifMatch))
        {
            return Problem(StatusCodes.Status428PreconditionRequired, "precondition_required", "Send the ETag of the profile in If-Match.");
        }

        var name = DisplayName.Normalize(await ReadDisplayNameAsync(context.Request, cancellationToken));
        if (!name.IsValid)
        {
            return Results.Problem(
                statusCode: StatusCodes.Status400BadRequest,
                detail: "The display name is not valid.",
                extensions: new Dictionary<string, object?> { ["code"] = "validation_error", ["reason"] = name.Reason });
        }

        var stored = await users.FindAsync(UserIds.ForAuthUid(authUid), cancellationToken);
        if (!IsActive(stored))
        {
            return OnboardingRequired();
        }

        if (!string.Equals(ifMatch.Trim(), stored!.ETag, StringComparison.Ordinal))
        {
            return PreconditionFailed();
        }

        var replaced = await users.TryReplaceAsync(stored.User with { DisplayName = name.Value }, stored.ETag, cancellationToken);
        if (replaced is null)
        {
            return PreconditionFailed();
        }

        return Profile(context, replaced);
    }

    /// <summary>The raw displayName, or null when the body is not JSON or displayName is missing, null or not a string.</summary>
    private static async Task<string?> ReadDisplayNameAsync(HttpRequest request, CancellationToken cancellationToken)
    {
        try
        {
            using var body = await JsonDocument.ParseAsync(request.Body, cancellationToken: cancellationToken);
            return body.RootElement.ValueKind == JsonValueKind.Object
                && body.RootElement.TryGetProperty("displayName", out var displayName)
                && displayName.ValueKind == JsonValueKind.String
                ? displayName.GetString()
                : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private static bool IsActive(StoredUser? stored) => stored is not null && stored.User.Status == "active";

    private static IResult Profile(HttpContext context, StoredUser stored)
    {
        context.Response.Headers.ETag = stored.ETag;
        context.Response.Headers.CacheControl = "no-store";
        return Results.Ok(new MeResponse(stored.User.Id, stored.User.Email, stored.User.DisplayName, stored.User.DefaultCurrency));
    }

    private static IResult OnboardingRequired() =>
        Problem(StatusCodes.Status403Forbidden, "onboarding_required", "Finish creating the gifto profile first.");

    private static IResult PreconditionFailed() =>
        Problem(StatusCodes.Status412PreconditionFailed, "precondition_failed", "The profile changed since it was read. Read it again.");

    private static IResult Problem(int status, string code, string detail) =>
        Results.Problem(
            statusCode: status,
            detail: detail,
            extensions: new Dictionary<string, object?> { ["code"] = code });
}

internal sealed record MeResponse(string Id, string? Email, string? DisplayName, string? DefaultCurrency);

internal sealed record UpdateMeRequest(string DisplayName);
internal sealed record UpdateCurrencyRequest(string Currency);
