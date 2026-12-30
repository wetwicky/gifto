using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class SharedPurchaseTests
{
    private static readonly UserId Reserver = new("reserver");
    private static readonly UserId Owner = new("owner");
    private static readonly UserId Alex = new("alex");
    private static readonly UserId Sam = new("sam");

    [Fact]
    public void PurchaseRecordsParticipantsInTheCapturedWishCurrency()
    {
        var purchase = SharedPurchase.Create(Reserver, Owner, new WishAmount(500_000, "CAD"), null, "EUR")!;
        purchase = purchase.SetParticipant(Reserver, Alex, 200_000).Purchase;
        purchase = purchase.SetParticipant(Reserver, Sam, 100_000).Purchase;
        purchase = purchase.SetParticipant(Reserver, Reserver, 200_000).Purchase;

        Assert.Equal("CAD", purchase.Currency);
        Assert.Equal(3, purchase.Participants.Count);
        Assert.Equal(200_000, purchase.Participants[Alex]);
        Assert.Equal(100_000, purchase.Participants[Sam]);
        Assert.Equal(200_000, purchase.Participants[Reserver]);
    }

    [Fact]
    public void ChangesAreImmutableAndStopAfterSettlement()
    {
        var empty = SharedPurchase.Create(Reserver, Owner, null, null, "CAD")!;
        var added = empty.SetParticipant(Reserver, Alex, 200_000).Purchase;
        var changed = added.SetParticipant(Reserver, Alex, 100_000).Purchase;
        var removed = changed.RemoveParticipant(Reserver, Alex).Purchase;

        Assert.Empty(empty.Participants);
        Assert.Equal(200_000, added.Participants[Alex]);
        Assert.Equal(100_000, changed.Participants[Alex]);
        Assert.Empty(removed.Participants);

        var settled = changed.MarkSettled();
        var (changeDecision, afterChange) = settled.SetParticipant(Reserver, Alex, 300_000);
        var (removeDecision, afterRemoval) = settled.RemoveParticipant(Reserver, Alex);
        Assert.Equal(PurchaseChangeDecision.Settled, changeDecision);
        Assert.Equal(PurchaseChangeDecision.Settled, removeDecision);
        Assert.Same(settled, afterChange);
        Assert.Same(settled, afterRemoval);
        Assert.Equal(100_000, settled.Participants[Alex]);
    }

    [Fact]
    public void RestoredPurchaseKeepsItsCurrencyAndSettlementLock()
    {
        var snapshot = new Dictionary<UserId, long> { [Alex] = 200_000, [Reserver] = 100_000 };
        var purchase = SharedPurchase.Restore(Reserver, Owner, "CAD", snapshot, settled: true)!;
        snapshot[Alex] = 1;

        Assert.Equal("CAD", purchase.Currency);
        Assert.Equal(200_000, purchase.Participants[Alex]);
        Assert.Equal(PurchaseChangeDecision.Settled, purchase.RemoveParticipant(Reserver, Alex).Decision);
    }

    [Fact]
    public void InvalidSnapshotsAreNotRestored()
    {
        Assert.Null(SharedPurchase.Restore(Reserver, Owner, "BAD",
            new Dictionary<UserId, long>(), settled: false));
        Assert.Null(SharedPurchase.Restore(Reserver, Owner, "CAD",
            new Dictionary<UserId, long> { [Owner] = 100 }, settled: false));
        Assert.Null(SharedPurchase.Restore(Reserver, Owner, "CAD",
            new Dictionary<UserId, long> { [Alex] = -1 }, settled: false));
        Assert.Null(SharedPurchase.Create(default, Owner, null, "CAD", null));
    }
}
