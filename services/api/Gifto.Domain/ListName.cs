namespace Gifto.Domain;

/// <summary>
/// US-GFT-14: the list name rules (design §5), the shared text rules with 80
/// characters at most.
/// </summary>
public static class ListName
{
    public const int MaxCharacters = 80;

    public static DisplayNameResult Normalize(string? raw) => UserText.Normalize(raw, MaxCharacters);
}
