using System.Security.Cryptography;
using System.Text;
using Gifto.Domain;

namespace Gifto.Api.Tests;

/// <summary>US-GFT-14: the projected list ETag (design §4.5, ADR 0003).</summary>
public sealed class ListETagTests
{
    private const string Id = "3f0c2a9e-6d1b-4c55-9a7e-2b8f0d4e1a63";
    private static readonly DateTimeOffset UpdatedAt = new(2026, 12, 25, 22, 10, 3, 512, TimeSpan.Zero);

    [Fact]
    public void IsTheQuotedPrefixedHashOfIdNameAndUpdatedAt()
    {
        var input = Id + "\n" + "No\u00EBl" + "\n" + "2026-12-25T22:10:03.5120000Z";
        var expected = "\"l1-" + Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(input))) + "\"";

        Assert.Equal(expected, ListETag.For(Id, "No\u00EBl", UpdatedAt));
    }

    [Fact]
    public void IsStableForTheSameDocument()
    {
        Assert.Equal(ListETag.For(Id, "No\u00EBl", UpdatedAt), ListETag.For(Id, "No\u00EBl", UpdatedAt));
    }

    [Fact]
    public void ChangesWhenTheNameOrUpdatedAtChanges()
    {
        var etag = ListETag.For(Id, "No\u00EBl", UpdatedAt);

        Assert.NotEqual(etag, ListETag.For(Id, "No\u00EBl 2026", UpdatedAt));
        Assert.NotEqual(etag, ListETag.For(Id, "No\u00EBl", UpdatedAt.AddTicks(1)));
    }

    [Fact]
    public void UsesUtcWhateverTheOffset()
    {
        var montreal = UpdatedAt.ToOffset(TimeSpan.FromHours(-5));

        Assert.Equal(ListETag.For(Id, "No\u00EBl", UpdatedAt), ListETag.For(Id, "No\u00EBl", montreal));
    }
}
