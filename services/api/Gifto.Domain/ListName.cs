namespace Gifto.Domain;

/// <summary>
/// List name rules: the shared text rules with an 80-
/// characters at most.
/// </summary>
public static class ListName
{
    public const int MaxCharacters = 80;

    public static DisplayNameResult Normalize(string? raw) => UserText.Normalize(raw, MaxCharacters);
}
