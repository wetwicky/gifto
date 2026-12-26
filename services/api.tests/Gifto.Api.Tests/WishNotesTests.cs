using System.Text.Json;
using Gifto.Domain;

namespace Gifto.Api.Tests;

/// <summary>US-GFT-15: wish notes validation and normalization rules (design §5.2).</summary>
public sealed class WishNotesTests
{
    [Fact]
    public void AbsentNullEmptyOrWhitespaceReturnsNullValid()
    {
        AssertValidNull(WishNotes.Normalize((JsonElement?)null));
        AssertValidNull(WishNotes.Normalize(JsonDocument.Parse("null").RootElement));
        AssertValidNull(WishNotes.Normalize(""));
        AssertValidNull(WishNotes.Normalize("   \n\r\n  \u00A0 "));
    }

    [Fact]
    public void NonStringJsonElementIsRefusedAsRequired()
    {
        var result = WishNotes.Normalize(JsonDocument.Parse("42").RootElement);

        Assert.False(result.IsValid);
        Assert.Equal("required", result.Reason);
    }

    [Fact]
    public void KeepsMultiLineTextNormalizesLineEndingsTrimsAndNfc()
    {
        var raw = "\r\n  e\u0301dition 2026\r\nCouverture rigide\rMerci  \n";
        var result = WishNotes.Normalize(raw);

        Assert.True(result.IsValid);
        Assert.Equal("\u00E9dition 2026\nCouverture rigide\nMerci", result.Value);
    }

    [Fact]
    public void Accepts1000CharactersAndRefuses1001()
    {
        Assert.True(WishNotes.Normalize(new string('a', 1000)).IsValid);

        var tooLong = WishNotes.Normalize(new string('a', 1001));
        Assert.False(tooLong.IsValid);
        Assert.Equal("too_long", tooLong.Reason);
    }

    [Fact]
    public void RefusesRawInputAbove20000Utf16Units()
    {
        var result = WishNotes.Normalize(new string('a', 20001));

        Assert.False(result.IsValid);
        Assert.Equal("too_long", result.Reason);
    }

    [Theory]
    [InlineData("a\tb")]
    [InlineData("a\0b")]
    [InlineData("a\u2028b")]
    [InlineData("a\u2029b")]
    [InlineData("a\u2066b")]
    [InlineData("a\u202Eb")]
    public void RefusesForbiddenCharactersExceptLineFeed(string raw)
    {
        var result = WishNotes.Normalize(raw);

        Assert.False(result.IsValid);
        Assert.Equal("invalid_characters", result.Reason);
    }

    private static void AssertValidNull(WishNotesResult result)
    {
        Assert.True(result.IsValid);
        Assert.Null(result.Value);
        Assert.Null(result.Reason);
    }
}
