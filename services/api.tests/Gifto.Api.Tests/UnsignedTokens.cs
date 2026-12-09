using System.Text;
using System.Text.Json;

namespace Gifto.Api.Tests;

internal static class UnsignedTokens
{
    public static string Create(string issuer, string audience, DateTimeOffset expires)
    {
        return Create(issuer, audience, expires, new Dictionary<string, object>());
    }

    /// <summary>A Firebase Auth emulator token for an email and password account.</summary>
    public static string EmailAccount(string projectId, string authUid, string email, bool emailVerified)
    {
        return Create(
            $"https://securetoken.google.com/{projectId}",
            projectId,
            DateTimeOffset.UtcNow.AddMinutes(10),
            new Dictionary<string, object>
            {
                ["sub"] = authUid,
                ["user_id"] = authUid,
                ["email"] = email,
                ["email_verified"] = emailVerified,
                ["firebase"] = new Dictionary<string, object>
                {
                    ["identities"] = new Dictionary<string, object> { ["email"] = new[] { email } },
                    ["sign_in_provider"] = "password",
                },
            });
    }

    private static string Create(
        string issuer,
        string audience,
        DateTimeOffset expires,
        IReadOnlyDictionary<string, object> claims)
    {
        var issuedAt = DateTimeOffset.UtcNow;
        var payload = new Dictionary<string, object>
        {
            ["iss"] = issuer,
            ["aud"] = audience,
            ["sub"] = "user-1",
            ["iat"] = issuedAt.ToUnixTimeSeconds(),
            ["exp"] = expires.ToUnixTimeSeconds(),
            ["auth_time"] = issuedAt.ToUnixTimeSeconds(),
        };
        foreach (var (name, value) in claims)
        {
            payload[name] = value;
        }

        var header = Base64Url("{\"alg\":\"none\",\"typ\":\"JWT\"}");
        var body = Base64Url(JsonSerializer.Serialize(payload));
        return $"{header}.{body}.";
    }

    private static string Base64Url(string value)
    {
        return Convert.ToBase64String(Encoding.UTF8.GetBytes(value))
            .TrimEnd('=')
            .Replace('+', '-')
            .Replace('/', '_');
    }
}
