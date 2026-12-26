using System.Globalization;
using System.Text;
using System.Text.Json;

namespace Gifto.Domain;

/// <summary>The outcome of <see cref="WishNotes.Normalize(string?)"/>: a stored value (or null for no notes), or the refusal reason.</summary>
public sealed record WishNotesResult(string? Value, string? Reason)
{
    public bool IsValid => Reason is null;
}

/// <summary>
/// US-GFT-15: optional multi-line wish notes (design §5.2). Line endings are
/// normalized to LF, tabs/other controls/separators/bidi are refused, leading
/// and trailing whitespace is trimmed, NFC-normalized, empty becomes null, and
/// at most 1,000 extended grapheme clusters are allowed.
/// </summary>
public static class WishNotes
{
    public const int MaxCharacters = 1000;
    public const int MaxRawLength = 20000;

    public static WishNotesResult Normalize(JsonElement? raw)
    {
        if (raw is null || raw.Value.ValueKind is JsonValueKind.Null or JsonValueKind.Undefined)
        {
            return new WishNotesResult(null, null);
        }

        if (raw.Value.ValueKind != JsonValueKind.String)
        {
            return Refused("required");
        }

        return Normalize(raw.Value.GetString());
    }

    public static WishNotesResult Normalize(string? raw)
    {
        if (raw is null)
        {
            return new WishNotesResult(null, null);
        }

        var normalized = raw
            .Replace("\r\n", "\n", StringComparison.Ordinal)
            .Replace("\r", "\n", StringComparison.Ordinal);

        if (normalized.Length > MaxRawLength)
        {
            return Refused("too_long");
        }

        foreach (var rune in normalized.EnumerateRunes())
        {
            if ((Rune.GetUnicodeCategory(rune) == UnicodeCategory.Control && rune.Value != '\n')
                || UserText.IsSeparatorOrBidi(rune.Value))
            {
                return Refused("invalid_characters");
            }
        }

        var value = normalized.Trim().Normalize(NormalizationForm.FormC);
        if (value.Length == 0)
        {
            return new WishNotesResult(null, null);
        }

        if (new StringInfo(value).LengthInTextElements > MaxCharacters)
        {
            return Refused("too_long");
        }

        return new WishNotesResult(value, null);
    }

    private static WishNotesResult Refused(string reason) => new(null, reason);
}
