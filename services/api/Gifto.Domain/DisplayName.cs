using System.Globalization;
using System.Text;

namespace Gifto.Domain;

/// <summary>The outcome of <see cref="DisplayName.Normalize"/>: a stored value, or the refusal reason.</summary>
public sealed record DisplayNameResult(string? Value, string? Reason)
{
    public bool IsValid => Reason is null;
}

/// <summary>
/// US-GFT-05: the display name rules (design §4). The raw value is checked for
/// forbidden characters before trimming, then trimmed, normalized to NFC, and
/// counted in extended grapheme clusters.
/// </summary>
public static class DisplayName
{
    public const int MaxCharacters = 50;
    private const int MaxRawLength = 1000;

    public static DisplayNameResult Normalize(string? raw)
    {
        if (raw is null)
        {
            return Refused("required");
        }

        if (raw.Length > MaxRawLength)
        {
            return Refused("too_long");
        }

        if (HasForbiddenCharacter(raw))
        {
            return Refused("invalid_characters");
        }

        var value = raw.Trim().Normalize(NormalizationForm.FormC);
        if (value.Length == 0)
        {
            return Refused("empty");
        }

        if (new StringInfo(value).LengthInTextElements > MaxCharacters)
        {
            return Refused("too_long");
        }

        return new DisplayNameResult(value, null);
    }

    private static bool HasForbiddenCharacter(string raw)
    {
        foreach (var rune in raw.EnumerateRunes())
        {
            if (Rune.GetUnicodeCategory(rune) == UnicodeCategory.Control || IsSeparatorOrBidi(rune.Value))
            {
                return true;
            }
        }

        return false;
    }

    private static bool IsSeparatorOrBidi(int codePoint) => codePoint switch
    {
        0x2028 or 0x2029 => true,
        0x061C or 0x200E or 0x200F => true,
        >= 0x202A and <= 0x202E => true,
        >= 0x2066 and <= 0x2069 => true,
        _ => false,
    };

    private static DisplayNameResult Refused(string reason) => new(null, reason);
}
