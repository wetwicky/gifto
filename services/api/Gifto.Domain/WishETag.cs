using System.Globalization;
using System.Security.Cryptography;
using System.Text;

namespace Gifto.Domain;

/// <summary>
/// US-GFT-15: the projected ETag of a wish as its owner sees it (design §4.6,
/// ADR 0003), never the Cosmos <c>_etag</c> and never dependent on reservations.
/// </summary>
public static class WishETag
{
    public static string For(string id, string name, string? notes, DateTimeOffset updatedAt)
    {
        var updated = updatedAt.UtcDateTime.ToString("yyyy-MM-dd'T'HH:mm:ss.fffffff'Z'", CultureInfo.InvariantCulture);
        var hash = SHA256.HashData(Encoding.UTF8.GetBytes(id + "\n" + name + "\n" + (notes ?? "") + "\n" + updated));
        return "\"w1-" + Convert.ToHexStringLower(hash) + "\"";
    }
}
