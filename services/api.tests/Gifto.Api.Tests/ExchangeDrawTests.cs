using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class ExchangeDrawTests
{
    [Theory]
    [InlineData(2)]
    [InlineData(4)]
    [InlineData(15)]
    public void DrawAssignsEveryParticipantExactlyOnceWithoutSelfAssignment(int count)
    {
        var participants = Enumerable.Range(0, count).Select(i => $"person-{i}").ToArray();
        for (var attempt = 0; attempt < 25; attempt++)
        {
            var draw = ExchangeDraw.Create(participants);
            Assert.NotNull(draw);
            Assert.Equal(participants.Order(), draw.Keys.Order());
            Assert.Equal(participants.Order(), draw.Values.Order());
            Assert.All(draw, pair => Assert.NotEqual(pair.Key, pair.Value));
        }
    }

    [Fact]
    public void InvalidParticipantsCannotBeDrawn()
    {
        Assert.Null(ExchangeDraw.Create([]));
        Assert.Null(ExchangeDraw.Create(["one"]));
        Assert.Null(ExchangeDraw.Create(["one", "one"]));
        Assert.Null(ExchangeDraw.Create(["one", " "]));
    }

    [Fact]
    public void InvalidStoredAssignmentsAreRejected()
    {
        var participants = new[] { "one", "two", "three" };
        Assert.False(ExchangeDraw.IsValid(participants, new Dictionary<string, string>
        {
            ["one"] = "two",
            ["two"] = "two",
            ["three"] = "one",
        }));
        Assert.False(ExchangeDraw.IsValid(participants, new Dictionary<string, string>
        {
            ["one"] = "two",
            ["two"] = "three",
            ["three"] = "two",
        }));
    }
}
