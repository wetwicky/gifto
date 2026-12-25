using System.Globalization;
using System.Text;
using Gifto.Domain;

namespace Gifto.Api.Tests;

/// <summary>US-GFT-14: list name normalization and validation (design §5), the display name rules with 80 characters.</summary>
public sealed class ListNameTests
{
    private static readonly string Family = "\U0001F468\u200D\U0001F469\u200D\U0001F467";

    [Theory]
    [InlineData("No\u00EBl", "No\u00EBl")]
    [InlineData("  No\u00EBl  ", "No\u00EBl")]
    [InlineData("\u00A0Anniversaire\u00A0", "Anniversaire")]
    [InlineData("No\u00EBl  2026", "No\u00EBl  2026")]
    [InlineData("no\u00EBl", "no\u00EBl")]
    public void ValidNames_AreTrimmedAndKeptAsTyped(string raw, string expected)
    {
        var result = ListName.Normalize(raw);

        Assert.True(result.IsValid);
        Assert.Equal(expected, result.Value);
        Assert.Null(result.Reason);
    }

    [Fact]
    public void DecomposedAccents_AreStoredInNfc()
    {
        var result = ListName.Normalize("Noe\u0308l");

        Assert.True(result.IsValid);
        Assert.Equal("No\u00EBl", result.Value);
        Assert.True(result.Value!.IsNormalized(NormalizationForm.FormC));
    }

    [Fact]
    public void EightyAsciiCharacters_AreAccepted_EightyOneAreTooLong()
    {
        Assert.True(ListName.Normalize(new string('a', 80)).IsValid);

        var tooLong = ListName.Normalize(new string('a', 81));
        Assert.False(tooLong.IsValid);
        Assert.Equal("too_long", tooLong.Reason);
    }

    [Fact]
    public void FiftyOneCharacters_AreAcceptedForAListName()
    {
        Assert.True(ListName.Normalize(new string('a', 51)).IsValid);
    }

    [Fact]
    public void EightyDecomposedAccents_CountAsEightyCharacters()
    {
        var eighty = string.Concat(Enumerable.Repeat("e\u0301", 80));
        Assert.Equal(160, eighty.Length);

        var result = ListName.Normalize(eighty);

        Assert.True(result.IsValid);
        Assert.Equal(80, result.Value!.Length);

        Assert.Equal("too_long", ListName.Normalize(string.Concat(Enumerable.Repeat("e\u0301", 81))).Reason);
    }

    [Fact]
    public void AFamilyEmoji_CountsAsOneCharacter()
    {
        var eighty = new string('a', 78) + " " + Family;
        Assert.Equal(80, new StringInfo(eighty).LengthInTextElements);
        Assert.True(ListName.Normalize(eighty).IsValid);

        Assert.Equal("too_long", ListName.Normalize("a" + eighty).Reason);
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData("\u00A0")]
    public void EmptyOrWhitespaceOnly_IsRefusedAsEmpty(string raw)
    {
        var result = ListName.Normalize(raw);

        Assert.False(result.IsValid);
        Assert.Equal("empty", result.Reason);
    }

    [Fact]
    public void NotAString_IsRefusedAsRequired()
    {
        var result = ListName.Normalize(null);

        Assert.False(result.IsValid);
        Assert.Equal("required", result.Reason);
    }

    [Theory]
    [InlineData("No\ne\u0308l")]
    [InlineData("No\u00EBl\t")]
    [InlineData("\tNo\u00EBl")]
    [InlineData("No\u00EBl\r")]
    [InlineData("No\u00EBl\u0000")]
    [InlineData("No\u00EBl\u0085")]
    [InlineData("No\u00EBl\u2028")]
    [InlineData("No\u00EBl\u2029")]
    [InlineData("No\u00EBl\u202E")]
    [InlineData("\u202ANo\u00EBl")]
    [InlineData("No\u00EBl\u2066x")]
    [InlineData("No\u00EBl\u200E")]
    [InlineData("No\u00EBl\u200F")]
    [InlineData("No\u00EBl\u061C")]
    public void ForbiddenCharacters_AreRefused_EvenAtTheEdges(string raw)
    {
        var result = ListName.Normalize(raw);

        Assert.False(result.IsValid);
        Assert.Equal("invalid_characters", result.Reason);
    }

    [Theory]
    [InlineData("Zo\u00E9 \U0001F468\u200D\U0001F469\u200D\U0001F467")]
    [InlineData("O\u2019Neil-Roy")]
    [InlineData("\u674E\u96F7")]
    [InlineData("\u0645\u062D\u0645\u062F")]
    public void LettersPunctuationAndJoiners_AreAllowed(string raw)
    {
        Assert.True(ListName.Normalize(raw).IsValid);
    }

    [Fact]
    public void ARawValueOver1000CodeUnits_IsTooLong()
    {
        Assert.Equal("too_long", ListName.Normalize(new string(' ', 1001) + "No\u00EBl").Reason);
    }
}
