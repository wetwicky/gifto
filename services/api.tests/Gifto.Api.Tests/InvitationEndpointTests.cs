using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Gifto.Api;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;

namespace Gifto.Api.Tests;

public sealed class InvitationEndpointTests : IDisposable
{
    private const string ProjectId = "demo-gifto";
    private readonly InMemoryUserStore _users = new();
    private readonly InMemoryRelationshipStore _relationships = new();
    private readonly InMemoryListStore _lists = new();
    private readonly InvitationFactory _factory;

    public InvitationEndpointTests() => _factory = new InvitationFactory(_users, _relationships, _lists);

    public void Dispose() => _factory.Dispose();

    [Fact]
    public async Task ExistingRecipientSeesOnlyIncomingInvitationsForTheirVerifiedEmail()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        Seed("other", "other@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        using var other = Client("other", "other@example.com");

        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = " ALEX@EXAMPLE.COM " })).StatusCode);
        var response = await alex.GetAsync("/v1/invitations");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.True(response.Headers.CacheControl?.NoStore);
        using var json = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var invitation = Assert.Single(json.RootElement.GetProperty("items").EnumerateArray());
        Assert.Equal("marie@example.com", invitation.GetProperty("fromEmail").GetString());
        Assert.Equal(JsonValueKind.Null, invitation.GetProperty("fromDisplayName").ValueKind);
        Assert.Equal(4, invitation.EnumerateObject().Count());
        Assert.Empty(await Items(marie));
        Assert.Empty(await Items(other));
    }

    [Fact]
    public async Task InboxReadsCurrentSenderNameAndOnlyForAuthorizedRecipient()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        Seed("other", "other@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        using var other = Client("other", "other@example.com");
        using var unverified = Client("alex", "alex@example.com", verified: false);
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        Assert.Equal(JsonValueKind.Null, Assert.Single(await Items(alex)).GetProperty("fromDisplayName").ValueKind);

        foreach (var name in new[] { "Marie", "Marie Nouvelle" })
        {
            var profile = await marie.GetAsync("/v1/me");
            using var patch = new HttpRequestMessage(HttpMethod.Patch, "/v1/me");
            patch.Headers.TryAddWithoutValidation("If-Match", profile.Headers.ETag!.ToString());
            patch.Content = JsonContent.Create(new { displayName = name });
            Assert.Equal(HttpStatusCode.OK, (await marie.SendAsync(patch)).StatusCode);
            var invitation = Assert.Single(await Items(alex));
            Assert.Equal(name, invitation.GetProperty("fromDisplayName").GetString());
            Assert.Equal("marie@example.com", invitation.GetProperty("fromEmail").GetString());
            Assert.Equal(4, invitation.EnumerateObject().Count());
            Assert.Empty(await Items(other));
            Assert.Empty(await Items(marie));
            Assert.Equal(HttpStatusCode.Forbidden, (await unverified.GetAsync("/v1/invitations")).StatusCode);
        }
    }

    [Theory]
    [InlineData("inactive")]
    [InlineData("deleting")]
    [InlineData("deleted")]
    public async Task InboxOmitsMissingAndNonActiveSendersOnlyForAuthorizedRecipient(string status)
    {
        Seed("alex", "alex@example.com");
        Seed("other", "other@example.com");
        Seed("inactive", "inactive@example.com");
        Seed("missing", "missing@example.com");
        Seed("named", "named@example.com");
        Seed("unnamed", "unnamed@example.com");
        var inactiveId = UserIds.ForAuthUid("inactive");
        var namedId = UserIds.ForAuthUid("named");
        _users.Seed(_users.Document(namedId)! with { DisplayName = "Named sender" });
        _users.Seed(_users.Document(inactiveId)! with { DisplayName = "Former sender" });
        using var alex = Client("alex", "alex@example.com");
        using var other = Client("other", "other@example.com");
        using var wrongEmail = Client("alex", "elsewhere@example.com");
        using var unverified = Client("alex", "alex@example.com", verified: false);
        var service = _factory.Services.GetRequiredService<RelationshipService>();
        await service.InviteAsync(inactiveId, "inactive@example.com", "alex@example.com", CancellationToken.None);
        await service.InviteAsync(UserIds.ForAuthUid("missing"), "missing@example.com", "alex@example.com", CancellationToken.None);
        await service.InviteAsync(namedId, "named@example.com", "alex@example.com", CancellationToken.None);
        await service.InviteAsync(UserIds.ForAuthUid("unnamed"), "unnamed@example.com", "alex@example.com", CancellationToken.None);
        await service.InviteAsync(namedId, "named@example.com", "other@example.com", CancellationToken.None);

        Assert.Equal(4, (await Items(alex)).Length);
        _users.Remove(UserIds.ForAuthUid("missing"));
        _users.Seed(_users.Document(inactiveId)! with { Status = status });

        var invitations = await Items(alex);
        Assert.Equal(2, invitations.Length);
        var named = Assert.Single(invitations, item => item.GetProperty("fromEmail").GetString() == "named@example.com");
        var unnamed = Assert.Single(invitations, item => item.GetProperty("fromEmail").GetString() == "unnamed@example.com");
        Assert.Equal("Named sender", named.GetProperty("fromDisplayName").GetString());
        Assert.Equal(JsonValueKind.Null, unnamed.GetProperty("fromDisplayName").ValueKind);
        Assert.All(invitations, item => Assert.Equal(4, item.EnumerateObject().Count()));
        Assert.Equal("named@example.com", Assert.Single(await Items(other)).GetProperty("fromEmail").GetString());
        Assert.Empty(await Items(wrongEmail));
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.GetAsync("/v1/invitations")).StatusCode);
    }

    [Fact]
    public async Task InvitationBeforeRegistrationAppearsAfterActualOnboarding()
    {
        Seed("marie", "marie@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await alex.GetAsync("/v1/invitations")).StatusCode);

        var onboard = await alex.PostAsJsonAsync("/v1/onboarding", new
        {
            ageAttested14Plus = true,
            termsVersion = "draft-2026-12-09",
            privacyVersion = "draft-2026-12-09",
        });
        Assert.Equal(HttpStatusCode.Created, onboard.StatusCode);
        Assert.Single(await Items(alex));
    }

    [Fact]
    public async Task UnverifiedOrDifferentCurrentEmailNeverReceivesStoredProfileEmailInvites()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var unverified = Client("alex", "alex@example.com", verified: false);
        using var different = Client("alex", "different@example.com");
        using var verified = Client("alex", "alex@example.com");
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        var denied = await unverified.GetAsync("/v1/invitations");
        Assert.Equal(HttpStatusCode.Forbidden, denied.StatusCode);
        Assert.Equal("email_unverified", await Code(denied));
        Assert.Empty(await Items(different));
        Assert.Single(await Items(verified));
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" })).StatusCode);
    }

    [Fact]
    public async Task ExistingProfileWithoutEmailSeesInvitationAfterEmailIsVerified()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", null);
        using var marie = Client("marie", "marie@example.com");
        using var unverified = Client("alex", "alex@example.com", verified: false);
        using var verified = Client("alex", "alex@example.com");
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.GetAsync("/v1/invitations")).StatusCode);
        Assert.Equal("marie@example.com", Assert.Single(await Items(verified)).GetProperty("fromEmail").GetString());
    }

    [Fact]
    public async Task UnauthenticatedAndInvalidRequestsDoNotCreateInvitations()
    {
        Seed("marie", "marie@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var anonymous = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonymous.GetAsync("/v1/invitations")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonymous.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "not an address" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "MARIE@example.com" })).StatusCode);
        Assert.Empty(_relationships.Documents);
    }

    [Fact]
    public async Task ParallelIdenticalRequestsCreateOneInvitation()
    {
        Seed("marie", "marie@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var start = new ManualResetEventSlim(false);
        var tasks = Enumerable.Range(0, 30).Select(_ => Task.Run(async () =>
        {
            start.Wait();
            return await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        })).ToArray();
        start.Set();
        var responses = await Task.WhenAll(tasks);
        Assert.Equal(1, responses.Count(response => response.StatusCode == HttpStatusCode.Created));
        Assert.Equal(29, responses.Count(response => response.StatusCode == HttpStatusCode.OK));
        Assert.Single(_relationships.Documents);
    }

    [Fact]
    public async Task SharedConnectedStateRejectsBothDirectionsAndClearsInvitations()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        var invitationId = Assert.Single(await Items(alex)).GetProperty("invitationId").GetString();
        Assert.Equal(HttpStatusCode.NoContent, (await alex.PostAsJsonAsync("/v1/invitations/accept",
            new { fromEmail = "marie@example.com", invitationId })).StatusCode);

        var first = await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        var second = await alex.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" });
        Assert.Equal(HttpStatusCode.Conflict, first.StatusCode);
        Assert.Equal("already_connected", await Code(first));
        Assert.Equal(HttpStatusCode.Conflict, second.StatusCode);
        Assert.Equal("already_connected", await Code(second));
        Assert.Empty(await Items(alex));
        Assert.Empty(await Items(marie));
        Assert.Single(_relationships.Documents);
        Assert.Equal("connected", _relationships.Documents.Single().Status);
    }

    [Fact]
    public async Task ConnectedStateDoesNotRevealRelationshipToDifferentAccountWithSameEmailClaim()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        Seed("impostor", "marie@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        using var impostor = Client("impostor", "marie@example.com");
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        var invitationId = Assert.Single(await Items(alex)).GetProperty("invitationId").GetString();
        Assert.Equal(HttpStatusCode.NoContent, (await alex.PostAsJsonAsync("/v1/invitations/accept",
            new { fromEmail = "marie@example.com", invitationId })).StatusCode);

        var response = await impostor.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("relationship_unavailable", await Code(response));
        Assert.Single(_relationships.Documents);
    }

    [Fact]
    public async Task OppositeDirectionInvitationsShareOneDocumentAndEachRecipientSeesTheirs()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        using var start = new ManualResetEventSlim(false);
        var first = Task.Run(async () =>
        {
            start.Wait();
            return await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        });
        var second = Task.Run(async () =>
        {
            start.Wait();
            return await alex.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" });
        });
        start.Set();
        Assert.Equal(HttpStatusCode.Created, (await first).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await second).StatusCode);
        Assert.Single(_relationships.Documents);
        Assert.Equal("alex@example.com", Assert.Single(await Items(marie)).GetProperty("fromEmail").GetString());
        Assert.Equal("marie@example.com", Assert.Single(await Items(alex)).GetProperty("fromEmail").GetString());
    }

    [Fact]
    public async Task ParallelOppositeInvitesAndAcceptanceNeverResurrectPendingAfterConnection()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        var invitationId = Assert.Single(await Items(alex)).GetProperty("invitationId").GetString();
        using var start = new ManualResetEventSlim(false);
        var tasks = Enumerable.Range(0, 20).Select(_ => Task.Run(async () =>
        {
            start.Wait();
            return await alex.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" });
        })).ToArray();
        var accept = Task.Run(async () =>
        {
            start.Wait();
            return await alex.PostAsJsonAsync("/v1/invitations/accept",
                new { fromEmail = "marie@example.com", invitationId });
        });
        start.Set();
        Assert.Equal(HttpStatusCode.NoContent, (await accept).StatusCode);
        await Task.WhenAll(tasks);
        Assert.Single(_relationships.Documents);
        Assert.Equal("connected", _relationships.Documents.Single().Status);
        Assert.Empty(await Items(alex));
        Assert.Empty(await Items(marie));
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task DecisionsAreRecipientOnlyAndNeverGrantListAccess(bool accept)
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        Seed("other", "other@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        using var other = Client("other", "other@example.com");
        using var unverified = Client("alex", "alex@example.com", false);
        using var wrongEmail = Client("alex", "other@example.com");
        using var anonymous = _factory.CreateClient();
        var listResponse = await alex.PostAsJsonAsync("/v1/lists", new { name = "Private" });
        Assert.Equal(HttpStatusCode.Created, listResponse.StatusCode);
        using var listJson = JsonDocument.Parse(await listResponse.Content.ReadAsStringAsync());
        var listId = listJson.RootElement.GetProperty("id").GetString()!;
        await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        var invitation = Assert.Single(await Items(alex));
        var payload = new { fromEmail = "marie@example.com", invitationId = invitation.GetProperty("invitationId").GetString() };
        var path = accept ? "/v1/invitations/accept" : "/v1/invitations/decline";
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonymous.PostAsJsonAsync(path, payload)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.PostAsJsonAsync(path, payload)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await other.PostAsJsonAsync(path, payload)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await wrongEmail.PostAsJsonAsync(path, payload)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.PostAsJsonAsync(path, new { fromEmail = "alex@example.com", payload.invitationId })).StatusCode);

        var response = await alex.PostAsJsonAsync(path, payload);
        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        Assert.True(response.Headers.CacheControl?.NoStore);
        Assert.Equal(HttpStatusCode.NotFound, (await alex.PostAsJsonAsync(path, payload)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await alex.PostAsJsonAsync(accept ? "/v1/invitations/decline" : "/v1/invitations/accept", payload)).StatusCode);
        Assert.Empty(await Items(alex));
        var relationship = Assert.Single(_relationships.Documents);
        Assert.Equal(accept ? "connected" : "pending", relationship.Status);
        if (accept)
        {
            Assert.Contains(UserIds.ForAuthUid("marie"), new[] { relationship.FirstUserId, relationship.SecondUserId });
            Assert.Contains(UserIds.ForAuthUid("alex"), new[] { relationship.FirstUserId, relationship.SecondUserId });
            Assert.Equal(HttpStatusCode.Conflict, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
            Assert.Equal(HttpStatusCode.Conflict, (await alex.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" })).StatusCode);
        }
        Assert.Empty(_lists.Document(listId)!.Grants);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{listId}")).StatusCode);
        using var visible = JsonDocument.Parse(await marie.GetStringAsync("/v1/lists"));
        Assert.Empty(visible.RootElement.GetProperty("items").EnumerateArray());
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task DecisionsRejectMissingOrInactiveSenderAndInactiveRecipient(bool accept)
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        var invitation = Assert.Single(await Items(alex));
        var payload = new { fromEmail = "marie@example.com", invitationId = invitation.GetProperty("invitationId").GetString() };
        var path = accept ? "/v1/invitations/accept" : "/v1/invitations/decline";
        var senderId = UserIds.ForAuthUid("marie");
        var sender = _users.Document(senderId)!;
        foreach (var status in new[] { "inactive", "deleting", "deleted" })
        {
            _users.Seed(sender with { Status = status });
            Assert.Equal(HttpStatusCode.NotFound, (await alex.PostAsJsonAsync(path, payload)).StatusCode);
        }
        _users.Remove(senderId);
        Assert.Equal(HttpStatusCode.NotFound, (await alex.PostAsJsonAsync(path, payload)).StatusCode);
        _users.Seed(sender);
        var recipient = _users.Document(UserIds.ForAuthUid("alex"))!;
        _users.Seed(recipient with { Status = "inactive" });
        Assert.Equal(HttpStatusCode.Forbidden, (await alex.PostAsJsonAsync(path, payload)).StatusCode);
        Assert.Equal("pending", Assert.Single(_relationships.Documents).Status);
    }

    [Fact]
    public async Task DeclinePreservesOppositeInvitationAndStaleDecisionCannotAffectReinvitation()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        await alex.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" });
        var old = Assert.Single(await Items(alex)).GetProperty("invitationId").GetString();
        var oldPayload = new { fromEmail = "marie@example.com", invitationId = old };
        Assert.Equal(HttpStatusCode.NoContent, (await alex.PostAsJsonAsync("/v1/invitations/decline", oldPayload)).StatusCode);
        Assert.Single(await Items(marie));
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        var fresh = Assert.Single(await Items(alex)).GetProperty("invitationId").GetString();
        Assert.NotEqual(old, fresh);
        Assert.Equal(HttpStatusCode.NotFound, (await alex.PostAsJsonAsync("/v1/invitations/accept", oldPayload)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await alex.PostAsJsonAsync("/v1/invitations/accept", new { fromEmail = "marie@example.com", invitationId = fresh })).StatusCode);
        Assert.Empty(await Items(marie));
        Assert.Equal("connected", Assert.Single(_relationships.Documents).Status);
    }

    [Fact]
    public async Task LegacySlotWithoutIdCanBeDecidedAndCannotActOnReinvitation()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        var stored = (await _relationships.FindAsync(Assert.Single(_relationships.Documents).Id, CancellationToken.None))!;
        var document = stored.Relationship;
        var legacy = document.FirstToSecond is not null
            ? document with { FirstToSecond = document.FirstToSecond with { InvitationId = null } }
            : document with { SecondToFirst = document.SecondToFirst! with { InvitationId = null } };
        Assert.True(await _relationships.TryReplaceAsync(legacy, stored.ETag, CancellationToken.None));
        var id = Assert.Single(await Items(alex)).GetProperty("invitationId").GetString();
        Assert.Equal(id, Assert.Single(await Items(alex)).GetProperty("invitationId").GetString());
        var request = new { fromEmail = "marie@example.com", invitationId = id };
        Assert.Equal(HttpStatusCode.NoContent, (await alex.PostAsJsonAsync("/v1/invitations/decline", request)).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await alex.PostAsJsonAsync("/v1/invitations/accept", request)).StatusCode);
        Assert.Single(await Items(alex));
    }

    [Fact]
    public async Task ConcurrentConflictingDecisionsHaveExactlyOneWinner()
    {
        Seed("marie", "marie@example.com");
        Seed("alex", "alex@example.com");
        using var marie = Client("marie", "marie@example.com");
        using var alex = Client("alex", "alex@example.com");
        await marie.PostAsJsonAsync("/v1/invitations", new { email = "alex@example.com" });
        var id = Assert.Single(await Items(alex)).GetProperty("invitationId").GetString();
        using var start = new ManualResetEventSlim(false);
        var tasks = Enumerable.Range(0, 30).Select(i => Task.Run(async () =>
        {
            start.Wait();
            return await alex.PostAsJsonAsync(i % 2 == 0 ? "/v1/invitations/accept" : "/v1/invitations/decline",
                new { fromEmail = "marie@example.com", invitationId = id });
        })).ToArray();
        start.Set();
        var responses = await Task.WhenAll(tasks);
        Assert.Single(responses, response => response.StatusCode == HttpStatusCode.NoContent);
        Assert.Equal(29, responses.Count(response => response.StatusCode == HttpStatusCode.NotFound));
        var winner = Array.FindIndex(responses, response => response.StatusCode == HttpStatusCode.NoContent);
        Assert.Equal(winner % 2 == 0 ? "connected" : "pending", Assert.Single(_relationships.Documents).Status);
        Assert.Empty(await Items(alex));
    }

    private void Seed(string uid, string? email) => _users.Seed(new UserDocument(
        UserIds.ForAuthUid(uid), uid, email, null, DateTimeOffset.UtcNow,
        "draft-2026-12-09", "draft-2026-12-09", DateTimeOffset.UtcNow, "active"));

    private HttpClient Client(string uid, string email, bool verified = true)
    {
        var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer", UnsignedTokens.EmailAccount(ProjectId, uid, email, verified));
        return client;
    }

    private static async Task<JsonElement[]> Items(HttpClient client)
    {
        using var json = JsonDocument.Parse(await client.GetStringAsync("/v1/invitations"));
        return json.RootElement.GetProperty("items").EnumerateArray().Select(item => item.Clone()).ToArray();
    }

    private static async Task<string?> Code(HttpResponseMessage response)
    {
        using var json = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return json.RootElement.GetProperty("code").GetString();
    }

    private sealed class InvitationFactory(InMemoryUserStore users, InMemoryRelationshipStore relationships, InMemoryListStore lists)
        : WebApplicationFactory<Program>
    {
        protected override IHost CreateHost(IHostBuilder builder)
        {
            builder.UseEnvironment("Development");
            builder.ConfigureHostConfiguration(config => config.AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["Auth:Issuer"] = $"https://securetoken.google.com/{ProjectId}",
                ["Auth:Audience"] = ProjectId,
                ["Auth:ProjectId"] = ProjectId,
                ["FIREBASE_AUTH_EMULATOR_HOST"] = "127.0.0.1:9099",
            }));
            return base.CreateHost(builder);
        }

        protected override void ConfigureWebHost(IWebHostBuilder builder) =>
            builder.ConfigureServices(services =>
            {
                services.Replace(ServiceDescriptor.Singleton<IUserStore>(users));
                services.Replace(ServiceDescriptor.Singleton<IRelationshipStore>(relationships));
                services.Replace(ServiceDescriptor.Singleton<IListStore>(lists));
            });
    }
}

internal sealed class InMemoryRelationshipStore : IRelationshipStore, IConditionalRelationshipDelete
{
    private readonly object _gate = new();
    private readonly Dictionary<string, StoredRelationship> _documents = new();
    private long _version;
    public Action? BeforeDelete { get; set; }

    public IReadOnlyList<RelationshipDocument> Documents
    {
        get { lock (_gate) { return _documents.Values.Select(value => value.Relationship).ToList(); } }
    }

    public Task<StoredRelationship?> FindAsync(string id, CancellationToken cancellationToken)
    {
        lock (_gate)
        {
            return Task.FromResult(_documents.GetValueOrDefault(id));
        }
    }

    public Task<bool> TryCreateAsync(RelationshipDocument relationship, CancellationToken cancellationToken)
    {
        lock (_gate)
        {
            if (_documents.ContainsKey(relationship.Id))
            {
                return Task.FromResult(false);
            }

            _documents[relationship.Id] = new StoredRelationship(relationship, NextETag());
            return Task.FromResult(true);
        }
    }

    public Task<bool> TryReplaceAsync(RelationshipDocument relationship, string etag, CancellationToken cancellationToken)
    {
        lock (_gate)
        {
            if (!_documents.TryGetValue(relationship.Id, out var current) || current.ETag != etag)
            {
                return Task.FromResult(false);
            }

            _documents[relationship.Id] = new StoredRelationship(relationship, NextETag());
            return Task.FromResult(true);
        }
    }

    public Task<bool> TryDeleteAsync(string id, string etag, CancellationToken cancellationToken)
    {
        var hook = BeforeDelete;
        BeforeDelete = null;
        hook?.Invoke();
        lock (_gate)
        {
            if (!_documents.TryGetValue(id, out var current) || current.ETag != etag)
            {
                return Task.FromResult(false);
            }
            _documents.Remove(id);
            return Task.FromResult(true);
        }
    }

    public Task<IReadOnlyList<RelationshipDocument>> FindPendingForEmailAsync(string email, CancellationToken cancellationToken)
    {
        lock (_gate)
        {
            return Task.FromResult<IReadOnlyList<RelationshipDocument>>(_documents.Values
                .Select(value => value.Relationship)
                .Where(item => item.Status == "pending" && (item.FirstEmail == email || item.SecondEmail == email))
                .ToList());
        }
    }

    private string NextETag() => $"\"v{++_version}\"";

    public Task<IReadOnlyList<RelationshipDocument>> FindForExportAsync(string userId, string? verifiedEmail, CancellationToken cancellationToken)
    {
        lock (_gate)
        {
            return Task.FromResult<IReadOnlyList<RelationshipDocument>>(_documents.Values.Select(value => value.Relationship)
                .Where(r => r.FirstUserId == userId || r.SecondUserId == userId ||
                    r.FirstToSecond?.SenderId == userId || r.SecondToFirst?.SenderId == userId ||
                    (verifiedEmail is not null && (r.FirstEmail == verifiedEmail || r.SecondEmail == verifiedEmail)))
                .ToList());
        }
    }

    public Task<IReadOnlyList<RelationshipDocument>> FindConnectedForEmailAsync(string email, CancellationToken cancellationToken)
    {
        lock (_gate)
        {
            return Task.FromResult<IReadOnlyList<RelationshipDocument>>(_documents.Values
                .Select(value => value.Relationship)
                .Where(item => item.Status == "connected" && (item.FirstEmail == email || item.SecondEmail == email))
                .ToList());
        }
    }
}
