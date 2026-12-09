using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class ListAccessPolicyTests
{
    private static readonly UserId Owner = new("owner");
    private static readonly UserId Grantee = new("grantee");
    private static readonly UserId Other = new("other");
    private static readonly UserId Stranger = new("stranger");

    [Fact]
    public void Read_OwnerOfActiveList_IsAllowed()
    {
        var decision = ListAccessPolicy.Read(Active(), Owner, hasConnection: false);

        Assert.Equal(AccessDecision.Allowed, decision);
    }

    [Fact]
    public void Read_GranteeWithConnection_IsAllowed()
    {
        var decision = ListAccessPolicy.Read(Active(Grantee), Grantee, hasConnection: true);

        Assert.Equal(AccessDecision.Allowed, decision);
    }

    [Fact]
    public void Read_GranteeWithoutConnection_IsNotFound()
    {
        var decision = ListAccessPolicy.Read(Active(Grantee), Grantee, hasConnection: false);

        Assert.Equal(AccessDecision.NotFound, decision);
    }

    [Fact]
    public void Read_Stranger_IsNotFound()
    {
        var decision = ListAccessPolicy.Read(Active(Grantee), Stranger, hasConnection: false);

        Assert.Equal(AccessDecision.NotFound, decision);
    }

    [Fact]
    public void Read_StrangerWithConnectionButNoGrant_IsNotFound()
    {
        var decision = ListAccessPolicy.Read(Active(Grantee), Stranger, hasConnection: true);

        Assert.Equal(AccessDecision.NotFound, decision);
    }

    [Theory]
    [MemberData(nameof(Viewers))]
    public void Read_DeletingList_IsNotFound(UserId viewer)
    {
        var decision = ListAccessPolicy.Read(Deleting(Grantee), viewer, hasConnection: true);

        Assert.Equal(AccessDecision.NotFound, decision);
    }

    [Fact]
    public void Write_Owner_IsAllowed()
    {
        Assert.Equal(AccessDecision.Allowed, ListAccessPolicy.Write(Active(), Owner));
    }

    [Fact]
    public void Write_Grantee_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.Write(Active(Grantee), Grantee));
    }

    [Fact]
    public void Write_Stranger_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.Write(Active(), Stranger));
    }

    [Theory]
    [MemberData(nameof(Viewers))]
    public void Write_DeletingList_IsNotFound(UserId viewer)
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.Write(Deleting(Grantee), viewer));
    }

    [Fact]
    public void Share_OwnerToConnection_IsAllowed()
    {
        Assert.Equal(ShareDecision.Allowed, ListAccessPolicy.Share(Active(), Owner, targetIsConnection: true));
    }

    [Fact]
    public void Share_OwnerToNonConnection_IsNotAConnection()
    {
        Assert.Equal(ShareDecision.NotAConnection, ListAccessPolicy.Share(Active(), Owner, targetIsConnection: false));
    }

    [Fact]
    public void Share_Grantee_IsNotFound()
    {
        Assert.Equal(ShareDecision.NotFound, ListAccessPolicy.Share(Active(Grantee), Grantee, targetIsConnection: true));
    }

    [Fact]
    public void Share_Stranger_IsNotFound()
    {
        Assert.Equal(ShareDecision.NotFound, ListAccessPolicy.Share(Active(), Stranger, targetIsConnection: true));
    }

    [Fact]
    public void Share_DeletingList_IsNotFound()
    {
        Assert.Equal(ShareDecision.NotFound, ListAccessPolicy.Share(Deleting(), Owner, targetIsConnection: true));
    }

    [Fact]
    public void Unshare_Owner_IsAllowed()
    {
        Assert.Equal(AccessDecision.Allowed, ListAccessPolicy.Unshare(Active(Grantee), Owner));
    }

    [Fact]
    public void Unshare_Grantee_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.Unshare(Active(Grantee), Grantee));
    }

    [Fact]
    public void Unshare_Stranger_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.Unshare(Active(Grantee), Stranger));
    }

    [Theory]
    [MemberData(nameof(Viewers))]
    public void Unshare_DeletingList_IsNotFound(UserId viewer)
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.Unshare(Deleting(Grantee), viewer));
    }

    [Fact]
    public void Reserve_GranteeWithConnection_FreeWish_IsAllowed()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(Grantee),
            Grantee,
            hasConnection: true,
            wishExists: true,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.Allowed, decision);
    }

    [Fact]
    public void Reserve_Owner_IsNotFound()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(Owner),
            Owner,
            hasConnection: true,
            wishExists: true,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.NotFound, decision);
    }

    [Fact]
    public void Reserve_Stranger_IsNotFound()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(Grantee),
            Stranger,
            hasConnection: false,
            wishExists: true,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.NotFound, decision);
    }

    [Fact]
    public void Reserve_GranteeWithoutConnection_IsNotFound()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(Grantee),
            Grantee,
            hasConnection: false,
            wishExists: true,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.NotFound, decision);
    }

    [Fact]
    public void Reserve_ConnectedUserWithoutGrant_IsNotFound()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(Grantee),
            Stranger,
            hasConnection: true,
            wishExists: true,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.NotFound, decision);
    }

    [Fact]
    public void Reserve_WishMissing_IsWishMissing()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(Grantee),
            Grantee,
            hasConnection: true,
            wishExists: false,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.WishMissing, decision);
    }

    [Fact]
    public void Reserve_AlreadyReserved_IsAlreadyReserved()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(Grantee),
            Grantee,
            hasConnection: true,
            wishExists: true,
            alreadyReserved: true);

        Assert.Equal(ReserveDecision.AlreadyReserved, decision);
    }

    [Fact]
    public void Reserve_StrangerDoesNotLearnThatTheWishIsMissing()
    {
        var decision = ListAccessPolicy.Reserve(
            Active(),
            Stranger,
            hasConnection: false,
            wishExists: false,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.NotFound, decision);
    }

    [Fact]
    public void Reserve_DeletingList_IsNotFound()
    {
        var decision = ListAccessPolicy.Reserve(
            Deleting(Grantee),
            Grantee,
            hasConnection: true,
            wishExists: true,
            alreadyReserved: false);

        Assert.Equal(ReserveDecision.NotFound, decision);
    }

    [Fact]
    public void ChangeVisibility_Reserver_IsAllowed()
    {
        Assert.Equal(AccessDecision.Allowed, ListAccessPolicy.ChangeVisibility(Active(Grantee), Grantee, Grantee));
    }

    [Fact]
    public void ChangeVisibility_ReserverAfterAccessRemoved_IsAllowed()
    {
        Assert.Equal(AccessDecision.Allowed, ListAccessPolicy.ChangeVisibility(Active(), Grantee, Grantee));
    }

    [Fact]
    public void ChangeVisibility_Owner_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.ChangeVisibility(Active(Grantee), Owner, Grantee));
    }

    [Fact]
    public void ChangeVisibility_OtherGrantee_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.ChangeVisibility(Active(Grantee, Other), Other, Grantee));
    }

    [Fact]
    public void ChangeVisibility_DeletingList_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.ChangeVisibility(Deleting(Grantee), Grantee, Grantee));
    }

    [Fact]
    public void CancelReservation_Reserver_IsAllowed()
    {
        Assert.Equal(AccessDecision.Allowed, ListAccessPolicy.CancelReservation(Active(Grantee), Grantee, Grantee));
    }

    [Fact]
    public void CancelReservation_ReserverAfterAccessRemoved_IsAllowed()
    {
        Assert.Equal(AccessDecision.Allowed, ListAccessPolicy.CancelReservation(Active(), Grantee, Grantee));
    }

    [Fact]
    public void CancelReservation_Owner_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.CancelReservation(Active(Grantee), Owner, Grantee));
    }

    [Fact]
    public void CancelReservation_OtherGrantee_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.CancelReservation(Active(Grantee, Other), Other, Grantee));
    }

    [Fact]
    public void CancelReservation_DeletingList_IsNotFound()
    {
        Assert.Equal(AccessDecision.NotFound, ListAccessPolicy.CancelReservation(Deleting(Grantee), Grantee, Grantee));
    }

    public static IEnumerable<object[]> Viewers()
    {
        yield return new object[] { Owner };
        yield return new object[] { Grantee };
        yield return new object[] { Stranger };
    }

    private static ListAccessSnapshot Active(params UserId[] grants) =>
        new(Owner, ListStatus.Active, grants);

    private static ListAccessSnapshot Deleting(params UserId[] grants) =>
        new(Owner, ListStatus.Deleting, grants);
}
