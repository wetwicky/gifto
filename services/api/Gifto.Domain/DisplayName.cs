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

    public static DisplayNameResult Normalize(string? raw) => UserText.Normalize(raw, MaxCharacters);
}
