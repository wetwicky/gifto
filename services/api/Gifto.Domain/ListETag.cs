using System.Globalization;
using System.Security.Cryptography;
using System.Text;

namespace Gifto.Domain;

/// <summary>
/// US-GFT-14: the ETag of a list as its owner sees it (design §4.5, ADR 0003):
/// a hash of the projected payload, never the Cosmos <c>_etag</c>, so a hidden
/// change to the list document cannot be detected through it.
/// </summary>
public static class ListETag
{
    public static string For(string id, string name, DateTimeOffset updatedAt)
    {
        var updated = updatedAt.UtcDateTime.ToString("yyyy-MM-dd'T'HH:mm:ss.fffffff'Z'", CultureInfo.InvariantCulture);
        var hash = SHA256.HashData(Encoding.UTF8.GetBytes(id + "\n" + name + "\n" + updated));
        return "\"l1-" + Convert.ToHexStringLower(hash) + "\"";
    }
}
