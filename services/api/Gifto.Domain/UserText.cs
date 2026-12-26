using System.Globalization;
using System.Text;

namespace Gifto.Domain;

/// <summary>
/// The text rules shared by the names a person types (display name, US-GFT-05;
/// list name, US-GFT-14; wish name, US-GFT-15). The raw value is checked for
/// forbidden characters before trimming, then trimmed, normalized to NFC, and
/// counted in extended grapheme clusters.
/// </summary>
internal static class UserText
{
    private const int DefaultMaxRawLength = 1000;

    internal static DisplayNameResult Normalize(string? raw, int maxCharacters, int maxRawLength = DefaultMaxRawLength)
    {
        if (raw is null)
        {
            return Refused("required");
        }

        if (raw.Length > maxRawLength)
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

        if (new StringInfo(value).LengthInTextElements > maxCharacters)
        {
            return Refused("too_long");
        }

        return new DisplayNameResult(value, null);
    }

    internal static bool IsSeparatorOrBidi(int codePoint) => codePoint switch
    {
        0x2028 or 0x2029 => true,
        0x061C or 0x200E or 0x200F => true,
        >= 0x202A and <= 0x202E => true,
        >= 0x2066 and <= 0x2069 => true,
        _ => false,
    };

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

    private static DisplayNameResult Refused(string reason) => new(null, reason);
}
