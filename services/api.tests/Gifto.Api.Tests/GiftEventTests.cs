using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class GiftEventTests
{
    private static readonly UserId Organizer = new("organizer");
    private static readonly UserId Marie = new("marie");
    private static readonly UserId Alex = new("alex");

    [Theory]
    [InlineData(2027, 3, 14, 2027, 3, 15)]
    [InlineData(2027, 3, 15, 2027, 3, 15)]
    [InlineData(2027, 3, 16, 2028, 3, 15)]
    [InlineData(2030, 4, 1, 2031, 3, 15)]
    public void YearlyOccurrenceUsesOriginalAnniversary(int year, int month, int day,
        int expectedYear, int expectedMonth, int expectedDay)
    {
        Assert.Equal(new DateOnly(expectedYear, expectedMonth, expectedDay),
            GiftEvent.NextYearlyOccurrence(new DateOnly(2027, 3, 15), new DateOnly(year, month, day)));
    }

    [Fact]
    public void LeapDayReturnsInLeapYearsWithoutDrifting()
    {
        var anniversary = new DateOnly(2024, 2, 29);
        Assert.Equal(new DateOnly(2025, 2, 28), GiftEvent.NextYearlyOccurrence(anniversary, new DateOnly(2025, 2, 28)));
        Assert.Equal(new DateOnly(2028, 2, 29), GiftEvent.NextYearlyOccurrence(anniversary, new DateOnly(2027, 3, 1)));
        Assert.Null(GiftEvent.NextYearlyOccurrence(anniversary, new DateOnly(9999, 12, 31)));
    }

    [Fact]
    public void Birthday_CapturesTheDateTargetCurrencyAndParticipants()
    {
        var source = new List<UserId> { Marie, Alex };
        var result = GiftEvent.Create(Organizer, GiftEventKind.Birthday, Marie, source,
            new DateOnly(2027, 3, 15), 300000, null, "CAD");
        source.Clear();

        Assert.NotNull(result);
        Assert.Equal(new DateOnly(2027, 3, 15), result.Date);
        Assert.Equal(new WishAmount(300000, "CAD"), result.Target);
        Assert.Equal(3, result.Participants.Count);
        Assert.Contains(Organizer, result.Participants);
        Assert.Contains(Marie, result.Participants);
        Assert.Contains(Alex, result.Participants);
    }

    [Fact]
    public void ExplicitCurrencyOverridesPreferenceWithoutConvertingOrChangingExistingEvent()
    {
        var first = GiftEvent.Create(Organizer, GiftEventKind.Exchange, null, [Alex],
            new DateOnly(2027, 1, 1), 200001, "EUR", "CAD");
        var second = GiftEvent.Create(Organizer, GiftEventKind.Exchange, null, [Alex],
            new DateOnly(2027, 1, 1), 200001, null, "USD");

        Assert.Equal(new WishAmount(200001, "EUR"), first?.Target);
        Assert.Equal(new WishAmount(200001, "USD"), second?.Target);
        Assert.Equal("EUR", first?.Target.Currency);
    }

    [Theory]
    [InlineData(-1)]
    [InlineData(1000000000000)]
    public void InvalidTarget_IsRejected(long amount) =>
        Assert.Null(GiftEvent.Create(Organizer, GiftEventKind.Exchange, null, [Alex],
            new DateOnly(2027, 1, 1), amount, "CAD", null));

    [Theory]
    [InlineData(null, null)]
    [InlineData("BAD", "CAD")]
    [InlineData("", "CAD")]
    public void MissingOrInvalidCurrency_IsRejected(string? selected, string? preference) =>
        Assert.Null(GiftEvent.Create(Organizer, GiftEventKind.Exchange, null, [Alex],
            new DateOnly(2027, 1, 1), 1, selected, preference));

    [Fact]
    public void BirthdayBeneficiaryMustBeAParticipant_AndExchangeHasNoBeneficiary()
    {
        Assert.Null(GiftEvent.Create(Organizer, GiftEventKind.Birthday, Marie, [Alex],
            new DateOnly(2027, 1, 1), 0, "CAD", null));
        Assert.Null(GiftEvent.Create(Organizer, GiftEventKind.Exchange, Marie, [Marie],
            new DateOnly(2027, 1, 1), 0, "CAD", null));
        Assert.Null(GiftEvent.Create(default, GiftEventKind.Exchange, null, [Alex],
            new DateOnly(2027, 1, 1), 0, "CAD", null));
    }
}
