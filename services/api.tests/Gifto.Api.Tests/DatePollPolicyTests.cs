using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class DatePollPolicyTests
{
    [Fact]
    public void OptionsMustBeDistinctNonemptyDatesWithinTheLimit()
    {
        var date = new DateOnly(2027, 12, 6);
        Assert.True(DatePollPolicy.ValidOptions([date, date.AddDays(1)]));
        Assert.False(DatePollPolicy.ValidOptions([]));
        Assert.False(DatePollPolicy.ValidOptions([date, date]));
        Assert.False(DatePollPolicy.ValidOptions([default]));
        Assert.False(DatePollPolicy.ValidOptions(Enumerable.Range(0, 21).Select(date.AddDays).ToArray()));
    }

    [Fact]
    public void VotesMayBeEmptyButMustBeDistinctProposedDates()
    {
        var first = new DateOnly(2027, 12, 6);
        var second = first.AddDays(1);
        Assert.True(DatePollPolicy.ValidVote([first, second], []));
        Assert.True(DatePollPolicy.ValidVote([first, second], [first, second]));
        Assert.False(DatePollPolicy.ValidVote([first, second], [first, first]));
        Assert.False(DatePollPolicy.ValidVote([first, second], [first.AddDays(7)]));
        Assert.False(DatePollPolicy.ValidVote([first, second], null));
    }
}
