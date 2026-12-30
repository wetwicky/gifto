namespace Gifto.Domain;

/// <summary>
/// Wish name rules: the shared single-line text
/// rules with at most 120 extended grapheme clusters and a 4,000 UTF-16 raw guard.
/// </summary>
public static class WishName
{
    public const int MaxCharacters = 120;
    public const int MaxRawLength = 4000;

    public static DisplayNameResult Normalize(string? raw) => UserText.Normalize(raw, MaxCharacters, MaxRawLength);
}
