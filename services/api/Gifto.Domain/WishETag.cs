using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace Gifto.Domain;

/// <summary>
/// US-GFT-15: the projected ETag of a wish as its owner sees it (design §4.6,
/// ADR 0003), never the Cosmos <c>_etag</c> and never dependent on reservations.
/// </summary>
public static class WishETag
{
    public static string For(string id, string name, string? notes, DateTimeOffset updatedAt, IReadOnlyList<string>? links = null)
    {
        var updated = updatedAt.UtcDateTime.ToString("yyyy-MM-dd'T'HH:mm:ss.fffffff'Z'", CultureInfo.InvariantCulture);
        var value = id + "\n" + name + "\n" + (notes ?? "") + "\n" + updated;
        if (links is { Count: > 0 })
        {
            value += "\n" + JsonSerializer.Serialize(links);
        }

        var hash = SHA256.HashData(Encoding.UTF8.GetBytes(value));
        return "\"w1-" + Convert.ToHexStringLower(hash) + "\"";
    }
}
