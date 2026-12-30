using System.Text.Json;
using Gifto.Api;
using Gifto.Infrastructure.Cosmos;
using Microsoft.Azure.Cosmos;

namespace Gifto.Api.Tests;

/// <summary>CI runs these against the local Cosmos emulator.</summary>
public sealed class CosmosRelationshipStoreTests : IDisposable
{
    private readonly CosmosOptions _options = new()
    {
        Endpoint = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT") ?? "http://localhost:8081/",
        Key = "ZW11bGF0b3I=",
        CreateIfMissing = true,
    };
    private readonly CosmosRelationshipStore _store;
    private readonly CosmosClient _cosmos;

    public CosmosRelationshipStoreTests()
    {
        _store = new CosmosRelationshipStore(_options);
        _cosmos = new CosmosClient(_options.Endpoint, _options.Key, new CosmosClientOptions
        {
            ConnectionMode = ConnectionMode.Gateway,
            LimitToEndpoint = true,
            UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
        });
    }

    public void Dispose()
    {
        _store.Dispose();
        _cosmos.Dispose();
    }

    [Fact]
    public async Task CreateAndReplaceAreAtomicAndPendingQueryIsScopedToEmail()
    {
        var id = Guid.NewGuid().ToString("N");
        var first = $"{id}@example.com";
        var second = $"other-{id}@example.com";
        var document = new RelationshipDocument(
            id, first, second, "pending", new InvitationSlot("sender", DateTimeOffset.UtcNow),
            null, null, null);
        var creates = await Task.WhenAll(Enumerable.Range(0, 10)
            .Select(_ => _store.TryCreateAsync(document, CancellationToken.None)));
        Assert.Single(creates, created => created);

        var container = await _cosmos.GetContainer(_options.Database, "relationships").ReadContainerAsync();
        Assert.Equal("/id", container.Resource.PartitionKeyPath);
        var stored = await _store.FindAsync(id, CancellationToken.None);
        Assert.NotNull(stored);
        var connected = document with
        {
            Status = "connected",
            FirstToSecond = null,
            FirstUserId = "sender",
            SecondUserId = "recipient",
            ConnectionVersion = "generation-1",
        };
        var replacements = await Task.WhenAll(Enumerable.Range(0, 10)
            .Select(_ => _store.TryReplaceAsync(connected, stored.ETag, CancellationToken.None)));
        Assert.Single(replacements, replaced => replaced);
        Assert.Equal("connected", (await _store.FindAsync(id, CancellationToken.None))?.Relationship.Status);
        Assert.Equal("generation-1", (await _store.FindAsync(id, CancellationToken.None))?.Relationship.ConnectionVersion);
        Assert.DoesNotContain(await _store.FindPendingForEmailAsync(second, CancellationToken.None), item => item.Id == id);
        Assert.Equal(id, Assert.Single(await _store.FindConnectedForEmailAsync(first, CancellationToken.None)).Id);
        Assert.Equal(id, Assert.Single(await _store.FindConnectedForEmailAsync(second, CancellationToken.None)).Id);
        Assert.Empty(await _store.FindConnectedForEmailAsync($"stranger-{id}@example.com", CancellationToken.None));
    }

    [Fact]
    public async Task ExportCandidatesFindBoundUsersAndPendingDirectionsWithoutMatchingUnrelatedUsers()
    {
        var id = Guid.NewGuid().ToString("N");
        var sender = $"sender-{id}";
        var recipient = $"recipient-{id}@example.com";
        var document = new RelationshipDocument(id, $"sender-{id}@example.com", recipient, "pending",
            new InvitationSlot(sender, DateTimeOffset.UtcNow), null, null, null);
        Assert.True(await _store.TryCreateAsync(document, CancellationToken.None));
        Assert.Contains(await _store.FindForExportAsync(sender, null, CancellationToken.None), item => item.Id == id);
        Assert.Contains(await _store.FindForExportAsync("unbound-" + id, recipient, CancellationToken.None), item => item.Id == id);
        Assert.DoesNotContain(await _store.FindForExportAsync("unrelated-" + id, null, CancellationToken.None), item => item.Id == id);
        var stored = (await _store.FindAsync(id, CancellationToken.None))!;
        Assert.True(await _store.TryReplaceAsync(document with
        {
            Status = "connected",
            FirstToSecond = null,
            FirstUserId = sender,
            SecondUserId = "bound-" + id,
        }, stored.ETag, CancellationToken.None));
        Assert.Contains(await _store.FindForExportAsync("bound-" + id, null, CancellationToken.None), item => item.Id == id);
    }

    [Fact]
    public async Task ConditionalDeleteRejectsStaleEtagsAndDoesNotDeleteAChangedRelationship()
    {
        var id = Guid.NewGuid().ToString("N");
        var document = new RelationshipDocument(id, "first@example.test", "second@example.test",
            "pending", null, null, null, null);
        Assert.True(await _store.TryCreateAsync(document, CancellationToken.None));
        var old = (await _store.FindAsync(id, CancellationToken.None))!;
        Assert.True(await _store.TryReplaceAsync(document with
        {
            FirstToSecond = new InvitationSlot("sender", DateTimeOffset.UtcNow),
        }, old.ETag, CancellationToken.None));

        Assert.False(await _store.TryDeleteAsync(id, old.ETag, CancellationToken.None));
        var current = (await _store.FindAsync(id, CancellationToken.None))!;
        Assert.NotNull(current.Relationship.FirstToSecond);
        Assert.True(await _store.TryDeleteAsync(id, current.ETag, CancellationToken.None));
        Assert.False(await _store.TryDeleteAsync(id, current.ETag, CancellationToken.None));
    }

    [Fact]
    public async Task ConcurrentDecisionsUseCosmosETagsAndCannotResurrectTheSlot()
    {
        var suffix = Guid.NewGuid().ToString("N");
        var marie = $"marie-{suffix}@example.com";
        var alex = $"alex-{suffix}@example.com";
        var users = new InMemoryUserStore();
        users.Seed(new UserDocument("marie", "auth-marie", marie, null,
            DateTimeOffset.UtcNow, "terms", "privacy", DateTimeOffset.UtcNow, "active"));
        var service = new RelationshipService(_store, TimeProvider.System);
        Assert.Equal(InvitationOutcome.Created, await service.InviteAsync("marie", marie, alex, CancellationToken.None));
        var invitation = Assert.Single(await service.InboundAsync(alex, CancellationToken.None));
        var decisions = await Task.WhenAll(Enumerable.Range(0, 20).Select(i =>
            service.DecideAsync("alex", alex, marie, invitation.InvitationId, i % 2 == 0, users, CancellationToken.None)));
        Assert.Single(decisions, won => won);
        Assert.Empty(await service.InboundAsync(alex, CancellationToken.None));
        Assert.False(await service.DecideAsync("alex", alex, marie, invitation.InvitationId, true, users, CancellationToken.None));
    }

    [Fact]
    public async Task ParallelInvitesAndAcceptanceUseOneSharedCosmosDocument()
    {
        var suffix = Guid.NewGuid().ToString("N");
        var marie = $"marie-{suffix}@example.com";
        var alex = $"alex-{suffix}@example.com";
        var users = new InMemoryUserStore();
        users.Seed(new UserDocument("marie", "auth-marie", marie, null,
            DateTimeOffset.UtcNow, "terms", "privacy", DateTimeOffset.UtcNow, "active"));
        var service = new RelationshipService(_store, TimeProvider.System);
        var calls = await Task.WhenAll(Enumerable.Range(0, 10)
            .Select(_ => service.InviteAsync("marie", marie, alex, CancellationToken.None)));
        Assert.Single(calls, outcome => outcome == InvitationOutcome.Created);
        Assert.Equal(9, calls.Count(outcome => outcome == InvitationOutcome.AlreadyPending));

        var invitation = Assert.Single(await service.InboundAsync(alex, CancellationToken.None));
        Assert.True(await service.DecideAsync("alex", alex, marie, invitation.InvitationId, true, users, CancellationToken.None));
        var after = await Task.WhenAll(Enumerable.Range(0, 10)
            .Select(_ => service.InviteAsync("marie", marie, alex, CancellationToken.None)));
        Assert.All(after, outcome => Assert.Equal(InvitationOutcome.AlreadyConnected, outcome));
        Assert.Empty(await service.InboundAsync(alex, CancellationToken.None));
    }

    [Fact]
    public async Task ConcurrentRemovalsAndReconnectionKeepDistinctVersions()
    {
        var suffix = Guid.NewGuid().ToString("N");
        var marie = $"marie-{suffix}@example.com";
        var alex = $"alex-{suffix}@example.com";
        var users = new InMemoryUserStore();
        users.Seed(new UserDocument("marie", "auth-marie", marie, null,
            DateTimeOffset.UtcNow, "terms", "privacy", DateTimeOffset.UtcNow, "active"));
        var service = new RelationshipService(_store, TimeProvider.System);
        Assert.Equal(InvitationOutcome.Created, await service.InviteAsync("marie", marie, alex, CancellationToken.None));
        var invitation = Assert.Single(await service.InboundAsync(alex, CancellationToken.None));
        Assert.True(await service.DecideAsync("alex", alex, marie, invitation.InvitationId, true, users, CancellationToken.None));
        var before = Assert.Single(await _store.FindConnectedForEmailAsync(alex, CancellationToken.None));
        Assert.NotNull(before.ConnectionVersion);
        var removals = await Task.WhenAll(Enumerable.Range(0, 10)
            .Select(_ => service.RemoveAsync("alex", alex, "marie", before.ConnectionVersion!, CancellationToken.None)));
        Assert.Single(removals, won => won);
        Assert.Equal(InvitationOutcome.Created, await service.InviteAsync("marie", marie, alex, CancellationToken.None));
        invitation = Assert.Single(await service.InboundAsync(alex, CancellationToken.None));
        Assert.True(await service.DecideAsync("alex", alex, marie, invitation.InvitationId, true, users, CancellationToken.None));
        var after = Assert.Single(await _store.FindConnectedForEmailAsync(alex, CancellationToken.None));
        Assert.NotEqual(before.ConnectionVersion, after.ConnectionVersion);
        Assert.False(await service.RemoveAsync("alex", alex, "marie", before.ConnectionVersion!, CancellationToken.None));
        Assert.Single(await _store.FindConnectedForEmailAsync(alex, CancellationToken.None));
    }
}
