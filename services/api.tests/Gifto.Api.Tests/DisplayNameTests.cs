using System.Globalization;
using System.Text;
using Gifto.Domain;

namespace Gifto.Api.Tests;

/// <summary>US-GFT-05: display name normalization and validation (design §4).</summary>
public sealed class DisplayNameTests
{
    private static readonly string Family = "\U0001F468\u200D\U0001F469\u200D\U0001F467";

    [Theory]
    [InlineData("Marie", "Marie")]
    [InlineData("  Marie  ", "Marie")]
    [InlineData("\u00A0Marie\u00A0", "Marie")]
    [InlineData("<b>Marie</b>", "<b>Marie</b>")]
    [InlineData("Jean  Luc", "Jean  Luc")]
    [InlineData("marie", "marie")]
    public void ValidNames_AreTrimmedAndKeptAsTyped(string raw, string expected)
    {
        var result = DisplayName.Normalize(raw);

        Assert.True(result.IsValid);
        Assert.Equal(expected, result.Value);
        Assert.Null(result.Reason);
    }

    [Fact]
    public void DecomposedAccents_AreStoredInNfc()
    {
        var decomposed = "E\u0301loi\u0308se";

        var result = DisplayName.Normalize(decomposed);

        Assert.True(result.IsValid);
        Assert.Equal("\u00C9lo\u00EFse", result.Value);
        Assert.True(result.Value!.IsNormalized(NormalizationForm.FormC));
    }

    [Fact]
    public void FiftyAsciiCharacters_AreAccepted_FiftyOneAreTooLong()
    {
        Assert.True(DisplayName.Normalize(new string('a', 50)).IsValid);

        var tooLong = DisplayName.Normalize(new string('a', 51));
        Assert.False(tooLong.IsValid);
        Assert.Equal("too_long", tooLong.Reason);
    }

    [Fact]
    public void FiftyDecomposedAccents_CountAsFiftyCharacters()
    {
        var fifty = string.Concat(Enumerable.Repeat("e\u0301", 50));
        Assert.Equal(100, fifty.Length);

        var result = DisplayName.Normalize(fifty);

        Assert.True(result.IsValid);
        Assert.Equal(50, result.Value!.Length);

        Assert.Equal("too_long", DisplayName.Normalize(string.Concat(Enumerable.Repeat("e\u0301", 51))).Reason);
    }

    [Fact]
    public void AFamilyEmoji_CountsAsOneCharacter()
    {
        var fifty = string.Concat(Enumerable.Repeat("a", 46)) + " " + Family;
        Assert.Equal(50, new StringInfo(fifty).LengthInTextElements);
        Assert.True(DisplayName.Normalize(fifty).IsValid);

        Assert.Equal("too_long", DisplayName.Normalize("a" + fifty).Reason);
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData("\u00A0")]
    public void EmptyOrWhitespaceOnly_IsRefusedAsEmpty(string raw)
    {
        var result = DisplayName.Normalize(raw);

        Assert.False(result.IsValid);
        Assert.Equal("empty", result.Reason);
    }

    [Fact]
    public void NotAString_IsRefusedAsRequired()
    {
        var result = DisplayName.Normalize(null);

        Assert.False(result.IsValid);
        Assert.Equal("required", result.Reason);
    }

    [Theory]
    [InlineData("Ma\nrie")]
    [InlineData("Marie\t")]
    [InlineData("\tMarie")]
    [InlineData("Marie\r")]
    [InlineData("Marie\u0000")]
    [InlineData("Marie\u0085")]
    [InlineData("Marie\u2028")]
    [InlineData("Marie\u2029")]
    [InlineData("Marie\u202E")]
    [InlineData("\u202AMarie")]
    [InlineData("Marie\u2066x")]
    [InlineData("Marie\u200E")]
    [InlineData("Marie\u200F")]
    [InlineData("Marie\u061C")]
    public void ForbiddenCharacters_AreRefused_EvenAtTheEdges(string raw)
    {
        var result = DisplayName.Normalize(raw);

        Assert.False(result.IsValid);
        Assert.Equal("invalid_characters", result.Reason);
    }

    [Theory]
    [InlineData("Zo\u00E9 \U0001F468\u200D\U0001F469\u200D\U0001F467")]
    [InlineData("O\u2019Neil-Roy")]
    [InlineData("\u674E\u96F7")]
    [InlineData("\u0645\u062D\u0645\u062F")]
    [InlineData("Ann\u200CMarie")]
    public void LettersPunctuationAndJoiners_AreAllowed(string raw)
    {
        Assert.True(DisplayName.Normalize(raw).IsValid);
    }

    [Fact]
    public void ARawValueOver1000CodeUnits_IsTooLong()
    {
        Assert.Equal("too_long", DisplayName.Normalize(new string(' ', 1001) + "Marie").Reason);
    }
}
