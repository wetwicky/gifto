using System.Text;
using System.Text.Json;

namespace Gifto.Api.Tests;

internal static class UnsignedTokens
{
    public static string Create(string issuer, string audience, DateTimeOffset expires)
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
