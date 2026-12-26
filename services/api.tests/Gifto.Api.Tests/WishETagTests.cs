using System.Security.Cryptography;
using System.Text;
using Gifto.Domain;

namespace Gifto.Api.Tests;

/// <summary>US-GFT-15: projected wish and list-detail ETags (design §4.6, ADR 0003).</summary>
public sealed class WishETagTests
{
    private const string ListId = "3f0c2a9e-6d1b-4c55-9a7e-2b8f0d4e1a63";
    private const string WishId = "8c1d5e2a-4b7f-4e0c-a3d9-6f2b1c8e7a45";
    private static readonly DateTimeOffset UpdatedAt = new(2026, 12, 25, 23, 5, 11, 204, TimeSpan.Zero);

    [Fact]
    public void WishETagIsQuotedPrefixedHashOfProjectedFields()
    {
        var input = WishId + "\nLivre de cuisine\n\u00E9dition 2026\n2026-12-25T23:05:11.2040000Z";
        var expected = "\"w1-" + Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(input))) + "\"";

        Assert.Equal(expected, WishETag.For(WishId, "Livre de cuisine", "\u00E9dition 2026", UpdatedAt));
    }

    [Fact]
    public void WishETagTreatsNullNotesAsEmptyStringAndUsesUtc()
    {
        var input = WishId + "\nLivre\n\n2026-12-25T23:05:11.2040000Z";
        var expected = "\"w1-" + Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(input))) + "\"";
        var montreal = UpdatedAt.ToOffset(TimeSpan.FromHours(-5));

        Assert.Equal(expected, WishETag.For(WishId, "Livre", null, montreal));
    }

    [Fact]
    public void ListDetailETagChangesWhenListOrAnyWishChanges()
    {
        var wish = new ListDetailWishProjection(WishId, "Livre", null, UpdatedAt);
        var empty = ListDetailETag.For(ListId, "No\u00EBl", UpdatedAt, []);
        var withWish = ListDetailETag.For(ListId, "No\u00EBl", UpdatedAt, [wish]);
        var renamedWish = ListDetailETag.For(ListId, "No\u00EBl", UpdatedAt, [wish with { Name = "Livre 2" }]);
        var renamedList = ListDetailETag.For(ListId, "No\u00EBl 2026", UpdatedAt, [wish]);

        Assert.StartsWith("\"d1-", empty, StringComparison.Ordinal);
        Assert.EndsWith("\"", empty, StringComparison.Ordinal);
        Assert.NotEqual(empty, withWish);
        Assert.NotEqual(withWish, renamedWish);
        Assert.NotEqual(withWish, renamedList);
    }
}
