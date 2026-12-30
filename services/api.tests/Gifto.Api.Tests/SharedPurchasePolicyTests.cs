using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class SharedPurchasePolicyTests
{
    private static readonly UserId Reserver = new("reserver");
    private static readonly UserId Owner = new("owner");
    private static readonly UserId Alex = new("alex");
    private static readonly UserId Stranger = new("stranger");

    [Fact]
    public void WishCurrencyCannotBeChangedAndPreferenceIsUsedOnlyWhenNeeded()
    {
        var amount = new WishAmount(100_000, "CAD");
        Assert.Equal("CAD", SharedPurchasePolicy.Currency(amount, null, "EUR"));
        Assert.Equal("CAD", SharedPurchasePolicy.Currency(amount, "cad", "EUR"));
        Assert.Null(SharedPurchasePolicy.Currency(amount, "EUR", "CAD"));
        Assert.Equal("CAD", SharedPurchasePolicy.Currency(null, null, "CAD"));
        Assert.Equal("EUR", SharedPurchasePolicy.Currency(null, "eur", "CAD"));
        Assert.Null(SharedPurchasePolicy.Currency(null, null, null));
        Assert.Null(SharedPurchasePolicy.Currency(null, "ZZZ", "CAD"));
    }

    [Fact]
    public void ReserverCanRecordParticipantsButNeverTheListOwner()
    {
        Assert.Equal(PurchaseChangeDecision.Allowed, Change(Reserver, Reserver));
        Assert.Equal(PurchaseChangeDecision.Allowed, Change(Reserver, Alex));
        Assert.Equal(PurchaseChangeDecision.Allowed, Change(Reserver, Stranger));
        Assert.Equal(PurchaseChangeDecision.NotFound, Change(Reserver, Owner));
        Assert.Equal(PurchaseChangeDecision.NotFound, Change(Stranger, Alex));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(WishAmount.MaxTenThousandths)]
    public void SupportedAmountsCanBeRecorded(long amount)
    {
        Assert.Equal(PurchaseChangeDecision.Allowed, Change(Reserver, Alex, amount: amount));
    }

    [Theory]
    [InlineData(-1)]
    [InlineData(WishAmount.MaxTenThousandths + 1)]
    public void AmountOutsideTheSupportedRangeIsRejected(long amount)
    {
        Assert.Equal(PurchaseChangeDecision.InvalidAmount, Change(Reserver, Alex, amount: amount));
    }

    [Fact]
    public void SettlementPreventsChangingOrRemovingParticipants()
    {
        Assert.Equal(PurchaseChangeDecision.Settled, Change(Reserver, Alex, settled: true));
        Assert.Equal(PurchaseChangeDecision.Settled, SharedPurchasePolicy.Remove(Reserver, Reserver, settled: true));
        Assert.Equal(PurchaseChangeDecision.NotFound, SharedPurchasePolicy.Remove(Stranger, Reserver, settled: true));
    }

    [Fact]
    public void ReserverCanRemoveParticipantsBeforeSettlement()
    {
        Assert.Equal(PurchaseChangeDecision.Allowed, SharedPurchasePolicy.Remove(Reserver, Reserver, settled: false));
    }

    private static PurchaseChangeDecision Change(UserId actor, UserId participant, bool settled = false,
        long amount = 200_000) =>
        SharedPurchasePolicy.Change(actor, Reserver, Owner, participant, settled, amount);
}
