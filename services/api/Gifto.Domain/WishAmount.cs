using System.Globalization;
using System.ComponentModel;
using System.Text.Json.Serialization;

namespace Gifto.Domain;

/// <summary>Amount in ten-thousandths of the named currency. No conversion is performed.</summary>
public sealed record WishAmount(
    [property: JsonRequired, JsonNumberHandling(JsonNumberHandling.Strict), Description(WishAmount.ScaleDescription)] long TenThousandths,
    string Currency)
{
    public const long MaxTenThousandths = 999999999999;
    public const string ScaleDescription = "Exact non-negative amount in ten-thousandths of the currency, not ISO minor units. Divide by 10000 for major units; maximum 999999999999.";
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
