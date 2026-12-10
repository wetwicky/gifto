using System.Security.Claims;
using System.Text.Json;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

/// <summary>
/// POST /v1/onboarding (architecture §5.1 step 5, ADR 0005): creates the gifto
/// profile once the age is attested, the email is verified and the current
/// policy and terms are accepted.
/// </summary>
internal static class OnboardingEndpoints
{
    private const int MaxVersionLength = 64;

    // Deny by default: the email must be verified (§9.1), except for the sign-in
    // providers listed here, whose tokens carry no verified email. Their profile
    // keeps no email. facebook.com is the only one (US-GFT-02); add a provider
    // here only with its own test.
    private static readonly HashSet<string> ProvidersWithoutVerifiedEmail = new(StringComparer.Ordinal)
    {
        "facebook.com",
    };

    public static void MapOnboarding(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/v1/onboarding", OnboardAsync)
            .WithName("onboard")
            .WithTags("onboarding")
            .WithDescription("Create the gifto profile after the age screen and the policy and terms acknowledgement.")
            .Produces<OnboardingResponse>(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status400BadRequest)
            .Produces(StatusCodes.Status401Unauthorized)
            .Produces(StatusCodes.Status403Forbidden)
            .Produces(StatusCodes.Status409Conflict);
    }

    private static async Task<IResult> OnboardAsync(
        OnboardingRequest request,
        ClaimsPrincipal user,
        IUserStore users,
        LegalVersions legalVersions,
        TimeProvider time,
        CancellationToken cancellationToken)
    {
        // Order (architecture §5.1 step 5): token, body, email, versions, create.
        var authUid = user.FindFirstValue("sub");
        if (string.IsNullOrWhiteSpace(authUid))
        {
            return Results.Unauthorized();
        }

        if (!request.AgeAttested14Plus)
        {
            return Problem(StatusCodes.Status400BadRequest, "age_attestation_required", "The age screen must be passed first.");
        }

        if (!IsVersion(request.TermsVersion) || !IsVersion(request.PrivacyVersion))
        {
            return Problem(StatusCodes.Status400BadRequest, "legal_versions_required", "The accepted terms and privacy policy versions are required.");
        }

        var emailVerified = string.Equals(user.FindFirstValue("email_verified"), "true", StringComparison.OrdinalIgnoreCase);
        var provider = SignInProvider(user);
        if (provider is null || (!emailVerified && !ProvidersWithoutVerifiedEmail.Contains(provider)))
        {
            return Problem(StatusCodes.Status403Forbidden, "email_unverified", "Verify the email address first.");
        }

        if (!legalVersions.Matches(request.TermsVersion.Trim(), request.PrivacyVersion.Trim()))
        {
            return Problem(StatusCodes.Status409Conflict, "legal_version_outdated", "The terms or the privacy policy changed. Read and accept them again.");
        }

        var now = time.GetUtcNow();
        var email = emailVerified ? user.FindFirstValue("email")?.Trim().ToLowerInvariant() : null;
        var profile = new UserDocument(
            Id: UserIds.ForAuthUid(authUid),
            AuthUid: authUid,
            Email: email,
            DisplayName: null,
            AgeAttestedAt: now,
            TermsVersion: request.TermsVersion.Trim(),
            PrivacyVersion: request.PrivacyVersion.Trim(),
            CreatedAt: now,
            Status: "active");

        if (!await users.TryCreateAsync(profile, cancellationToken))
        {
            return Problem(StatusCodes.Status409Conflict, "profile_exists", "This account already has a gifto profile.");
        }

        return Results.Created("/v1/me", new OnboardingResponse(profile.Id, profile.Email));
    }

    private static bool IsVersion(string? value) =>
        !string.IsNullOrWhiteSpace(value) && value.Trim().Length <= MaxVersionLength;

    private static string? SignInProvider(ClaimsPrincipal user)
    {
        var firebase = user.FindFirstValue("firebase");
        if (string.IsNullOrEmpty(firebase))
        {
            return null;
        }

        try
        {
            using var document = JsonDocument.Parse(firebase);
            return document.RootElement.TryGetProperty("sign_in_provider", out var provider)
                ? provider.GetString()
                : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    private static IResult Problem(int status, string code, string detail) =>
        Results.Problem(
            statusCode: status,
            detail: detail,
            extensions: new Dictionary<string, object?> { ["code"] = code });
}

internal sealed record OnboardingRequest(bool AgeAttested14Plus, string TermsVersion, string PrivacyVersion);

internal sealed record OnboardingResponse(string Id, string? Email);
