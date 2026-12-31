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
    public void ExclusionsAreRespectedAndImpossibleDrawsAreNotPartial()
    {
        var participants = new[] { "owner", "marie", "alex", "sam" };
        var exclusions = new[]
        {
            new DrawExclusion("owner", "marie"),
            new DrawExclusion("marie", "owner"),
            new DrawExclusion("alex", "sam"),
        };
        for (var i = 0; i < 50; i++)
        {
            var result = ExchangeDraw.CreateExcluding(participants, exclusions);
            Assert.NotNull(result);
            Assert.True(ExchangeDraw.IsValid(participants, result));
            Assert.All(exclusions, excluded => Assert.NotEqual(excluded.RecipientId, result[excluded.GiverId]));
        }
        Assert.Null(ExchangeDraw.CreateExcluding(["a", "b"], [new DrawExclusion("a", "b")]));
        Assert.False(ExchangeDraw.ValidExclusions(participants, [new DrawExclusion("alex", "outsider")]));
        Assert.False(ExchangeDraw.ValidExclusions(participants, [new DrawExclusion("alex", "alex")]));
    }

    [Fact]
    public void AllThreePersonExclusionGraphsMatchExhaustiveFeasibility()
    {
        var people = new[] { "a", "b", "c" };
        var pairs = (from giver in people
                     from recipient in people
                     where giver != recipient
                     select new DrawExclusion(giver, recipient)).ToArray();
        for (var mask = 0; mask < 1 << pairs.Length; mask++)
        {
            var excluded = pairs.Where((_, index) => (mask & (1 << index)) != 0).ToArray();
            var expected = new[]
            {
                new[] { "b", "c", "a" },
                new[] { "c", "a", "b" },
            }.Any(assignment => people.Select((giver, index) => new DrawExclusion(giver, assignment[index]))
                .All(pair => !excluded.Contains(pair)));
            var actual = ExchangeDraw.CreateExcluding(people, excluded);
            Assert.Equal(expected, actual is not null);
            if (actual is not null)
            {
                Assert.True(ExchangeDraw.IsValid(people, actual));
                Assert.All(excluded, pair => Assert.NotEqual(pair.RecipientId, actual[pair.GiverId]));
            }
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
