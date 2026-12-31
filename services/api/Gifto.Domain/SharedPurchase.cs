using System.Collections.Immutable;

namespace Gifto.Domain;

public sealed class SharedPurchase
{
    private SharedPurchase(UserId reserver, UserId listOwner, string currency,
        ImmutableDictionary<UserId, long> participants, bool settled)
    {
        Reserver = reserver;
        ListOwner = listOwner;
        Currency = currency;
        Participants = participants;
        Settled = settled;
    }

    public UserId Reserver { get; }
    public UserId ListOwner { get; }
    public string Currency { get; }
    public ImmutableDictionary<UserId, long> Participants { get; }
    public bool Settled { get; }

    public static SharedPurchase? Create(UserId reserver, UserId listOwner, WishAmount? wishAmount,
        string? chosenCurrency, string? preference)
    {
        var currency = SharedPurchasePolicy.Currency(wishAmount, chosenCurrency, preference);
        return currency is null || reserver == listOwner ||
            string.IsNullOrWhiteSpace(reserver.Value) || string.IsNullOrWhiteSpace(listOwner.Value)
            ? null
            : new SharedPurchase(reserver, listOwner, currency, ImmutableDictionary<UserId, long>.Empty, false);
    }

    public static SharedPurchase? Restore(UserId reserver, UserId listOwner, string currency,
        IReadOnlyDictionary<UserId, long> participants, bool settled)
    {
        var purchase = Create(reserver, listOwner, null, currency, null);
        if (purchase is null) return null;
        foreach (var (participant, amount) in participants)
        {
            var (decision, updated) = purchase.SetParticipant(reserver, participant, amount);
            if (decision != PurchaseChangeDecision.Allowed) return null;
            purchase = updated;
        }
        return settled ? purchase.MarkSettled() : purchase;
    }

    public (PurchaseChangeDecision Decision, SharedPurchase Purchase) SetParticipant(
        UserId actor, UserId participant, long amountTenThousandths)
    {
        var decision = SharedPurchasePolicy.Change(actor, Reserver, ListOwner, participant, Settled, amountTenThousandths);
        return decision == PurchaseChangeDecision.Allowed
            ? (decision, Copy(Participants.SetItem(participant, amountTenThousandths), Settled))
            : (decision, this);
    }

    public (PurchaseChangeDecision Decision, SharedPurchase Purchase) RemoveParticipant(UserId actor, UserId participant)
    {
        var decision = SharedPurchasePolicy.Remove(actor, Reserver, Settled);
        if (decision != PurchaseChangeDecision.Allowed) return (decision, this);
        if (!Participants.ContainsKey(participant)) return (PurchaseChangeDecision.NotFound, this);
        return (decision, Copy(Participants.Remove(participant), Settled));
    }

    // Persist this state atomically with the settlement that requires it.
    public SharedPurchase MarkSettled() => Settled ? this : Copy(Participants, true);

    private SharedPurchase Copy(ImmutableDictionary<UserId, long> participants, bool settled) =>
        new(Reserver, ListOwner, Currency, participants, settled);
}
