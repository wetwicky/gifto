using System.Globalization;
using System.Text.Json.Serialization;

namespace Gifto.Domain;

/// <summary>Amount in hundredths of the named currency. No conversion is performed.</summary>
public sealed record WishAmount([property: JsonNumberHandling(JsonNumberHandling.Strict)] int MinorUnits, string Currency)
{
    public const int MaxMinorUnits = 999999999;
}

public static class CurrencyCodes
{
    private static readonly HashSet<string> Supported = CultureInfo
        .GetCultures(CultureTypes.SpecificCultures)
        .Select(culture => new RegionInfo(culture.Name).ISOCurrencySymbol)
        .Where(code => code != "XXX")
        .ToHashSet(StringComparer.Ordinal);

    public static bool IsSupported(string? code) => code is not null && Supported.Contains(code);
}
