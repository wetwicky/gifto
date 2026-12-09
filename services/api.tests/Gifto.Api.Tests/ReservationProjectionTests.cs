using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class ReservationProjectionTests
{
    private static readonly UserId Owner = new("owner");
    private static readonly UserId Reserver = new("reserver");
    private static readonly UserId Grantee = new("grantee");

    [Theory]
    [MemberData(nameof(Viewers))]
    public void NoReservation_LooksAvailable(UserId viewer)
    {
        var view = ReservationProjection.For(viewer, Owner, null, UnusedName);

        Assert.Null(view);
    }

    [Fact]
    public void Owner_Nothing_LooksAvailable()
    {
        var view = ReservationProjection.For(Owner, Owner, Reserved(ReservationVisibility.Nothing), UnusedName);

        Assert.Null(view);
    }

    [Fact]
    public void Owner_ReservedAnonymous_ShowsReservedWithoutName()
    {
        var view = ReservationProjection.For(
            Owner,
            Owner,
            Reserved(ReservationVisibility.ReservedAnonymous),
            UnusedName);

        Assert.Equal(new ReservationView(true, null, false), view);
    }

    [Fact]
    public void Owner_Full_ShowsReserverName_AndIsNotMine()
    {
        var view = ReservationProjection.For(Owner, Owner, Reserved(ReservationVisibility.Full), DisplayName);

        Assert.Equal(new ReservationView(true, "Ada", false), view);
    }

    [Fact]
    public void Owner_Full_WhenReserverIsTheOwner_IsNotMine()
    {
        var reservation = new Reservation(Owner, ReservationVisibility.Full);

        var view = ReservationProjection.For(Owner, Owner, reservation, static id => id.Value);

        Assert.Equal(new ReservationView(true, "owner", false), view);
    }

    [Theory]
    [InlineData(ReservationVisibility.Nothing)]
    [InlineData(ReservationVisibility.ReservedAnonymous)]
    [InlineData(ReservationVisibility.Full)]
    public void Reserver_SeesOwnName_AndIsMine(ReservationVisibility visibility)
    {
        var view = ReservationProjection.For(Reserver, Owner, Reserved(visibility), DisplayName);

        Assert.Equal(new ReservationView(true, "Ada", true), view);
    }

    [Theory]
    [InlineData(ReservationVisibility.Nothing)]
    [InlineData(ReservationVisibility.ReservedAnonymous)]
    [InlineData(ReservationVisibility.Full)]
    public void OtherGrantee_SeesReserverName_AndIsNotMine(ReservationVisibility visibility)
    {
        var view = ReservationProjection.For(Grantee, Owner, Reserved(visibility), DisplayName);

        Assert.Equal(new ReservationView(true, "Ada", false), view);
    }

    [Theory]
    [MemberData(nameof(Viewers))]
    public void UnknownVisibility_Throws(UserId viewer)
    {
        var reservation = Reserved((ReservationVisibility)42);

        Assert.Throws<ArgumentOutOfRangeException>(
            () => ReservationProjection.For(viewer, Owner, reservation, DisplayName));
    }

    public static IEnumerable<object[]> Viewers()
    {
        yield return new object[] { Owner };
        yield return new object[] { Grantee };
        yield return new object[] { Reserver };
    }

    private static Reservation Reserved(ReservationVisibility visibility) => new(Reserver, visibility);

    private static string DisplayName(UserId id) =>
        id == Reserver ? "Ada" : throw new InvalidOperationException(id.Value);

    private static string UnusedName(UserId id) =>
        throw new InvalidOperationException(id.Value);
}
