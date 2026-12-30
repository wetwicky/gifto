using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace Gifto.Domain;

/// <summary>Owner-visible fields of a wish used to compute <see cref="ListDetailETag"/>.</summary>
public sealed record ListDetailWishProjection(string Id, string Name, string? Notes, DateTimeOffset UpdatedAt, IReadOnlyList<string>? Links = null, WishAmount? Amount = null);

/// <summary>
/// Projected ETag of <c>GET /v1/lists/{listId}</c> (
/// ADR 0003). Changes when the list or any wish changes, never when a reservation changes.
/// </summary>
public static class ListDetailETag
{
    public static string For(
        string listId,
        string listName,
        DateTimeOffset listUpdatedAt,
        IEnumerable<ListDetailWishProjection> wishes)
    {
        var builder = new StringBuilder();
        builder.Append(listId)
            .Append('\n')
            .Append(listName)
            .Append('\n')
            .Append(FormatUtc(listUpdatedAt));

        foreach (var wish in wishes)
        {
            builder.Append('\n')
                .Append(wish.Id)
                .Append('\n')
                .Append(wish.Name)
                .Append('\n')
                .Append(wish.Notes ?? "")
                .Append('\n')
                .Append(FormatUtc(wish.UpdatedAt));
            if (wish.Links is { Count: > 0 })
            {
                builder.Append('\n').Append(JsonSerializer.Serialize(wish.Links));
            }

            if (wish.Amount is not null)
            {
                builder.Append("\namount:")
                    .Append(wish.Amount.TenThousandths.ToString(CultureInfo.InvariantCulture))
                    .Append(':').Append(wish.Amount.Currency);
            }
        }

        var hash = SHA256.HashData(Encoding.UTF8.GetBytes(builder.ToString()));
        return "\"d1-" + Convert.ToHexStringLower(hash) + "\"";
    }

    private static string FormatUtc(DateTimeOffset value) =>
        value.UtcDateTime.ToString("yyyy-MM-dd'T'HH:mm:ss.fffffff'Z'", CultureInfo.InvariantCulture);
}
