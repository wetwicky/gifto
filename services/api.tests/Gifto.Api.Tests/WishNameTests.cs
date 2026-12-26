using Gifto.Domain;

namespace Gifto.Api.Tests;

/// <summary>US-GFT-15: wish name validation and normalization rules (design §5.1).</summary>
public sealed class WishNameTests
{
    [Fact]
    public void AcceptsValidNameAndTrimsToNfc()
    {
        var result = WishName.Normalize("  Livre de cuisine  ");

        Assert.True(result.IsValid);
        Assert.Equal("Livre de cuisine", result.Value);
        Assert.Null(result.Reason);
    }

    [Fact]
    public void NormalizesDecomposedCharactersToNfc()
    {
        var decomposed = "e\u0301dition";
        var result = WishName.Normalize(decomposed);

        Assert.True(result.IsValid);
        Assert.Equal("\u00E9dition", result.Value);
    }

    [Fact]
    public void Accepts120CharactersAndRefuses121()
    {
        Assert.True(WishName.Normalize(new string('a', 120)).IsValid);

        var tooLong = WishName.Normalize(new string('a', 121));
        Assert.False(tooLong.IsValid);
        Assert.Equal("too_long", tooLong.Reason);
    }

    [Fact]
    public void Accepts120LongEmojiGraphemesWithinRawGuard()
    {
        // A family emoji sequence is 11 UTF-16 code units; 120 of them = 1,320 UTF-16 units (> 1,000, <= 4,000).
        const string family = "\U0001F468\u200D\U0001F469\u200D\U0001F467\u200D\U0001F466";
        var input = string.Concat(Enumerable.Repeat(family, 120));

        Assert.True(input.Length > 1000);
        var result = WishName.Normalize(input);

        Assert.True(result.IsValid);
        Assert.Equal(input, result.Value);
    }

    [Fact]
    public void RefusesNullEmptyAndWhitespace()
    {
        Assert.Equal("required", WishName.Normalize(null).Reason);
        Assert.Equal("empty", WishName.Normalize("").Reason);
        Assert.Equal("empty", WishName.Normalize("   \u00A0  ").Reason);
    }

    [Theory]
    [InlineData("a\nb")]
    [InlineData("a\tb")]
    [InlineData("a\u2028b")]
    [InlineData("a\u202Eb")]
    public void RefusesForbiddenCharacters(string raw)
    {
        var result = WishName.Normalize(raw);

        Assert.False(result.IsValid);
        Assert.Equal("invalid_characters", result.Reason);
    }
}
