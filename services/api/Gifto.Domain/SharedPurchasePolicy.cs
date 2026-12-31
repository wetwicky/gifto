namespace Gifto.Domain;

public enum PurchaseChangeDecision
{
    Allowed,
    NotFound,
    Settled,
    InvalidAmount,
}

public static class SharedPurchasePolicy
{
    public static string? Currency(WishAmount? wishAmount, string? chosen, string? preference)
    {
        var selected = chosen?.Trim().ToUpperInvariant();
        if (selected is not null && !CurrencyCodes.IsSupported(selected)) return null;
        if (wishAmount is not null)
        {
            return CurrencyCodes.IsSupported(wishAmount.Currency) &&
                (selected is null || selected == wishAmount.Currency) ? wishAmount.Currency : null;
        }

        var currency = selected ?? preference?.Trim().ToUpperInvariant();
        return CurrencyCodes.IsSupported(currency) ? currency : null;
    }

    public static PurchaseChangeDecision Change(UserId actor, UserId reserver, UserId listOwner,
        UserId participant, bool settled, long amountTenThousandths)
    {
        if (actor != reserver || actor == listOwner || participant == listOwner ||
            string.IsNullOrWhiteSpace(actor.Value) || string.IsNullOrWhiteSpace(participant.Value))
            return PurchaseChangeDecision.NotFound;
        if (settled) return PurchaseChangeDecision.Settled;
        return amountTenThousandths is < 0 or > WishAmount.MaxTenThousandths
            ? PurchaseChangeDecision.InvalidAmount
            : PurchaseChangeDecision.Allowed;
    }

    public static PurchaseChangeDecision Remove(UserId actor, UserId reserver, bool settled) =>
        actor != reserver || string.IsNullOrWhiteSpace(actor.Value) ? PurchaseChangeDecision.NotFound
        : settled ? PurchaseChangeDecision.Settled
        : PurchaseChangeDecision.Allowed;
}
