using System.Net;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;

namespace Gifto.Api.Tests;

/// <summary>
/// Tests for GET and PATCH /v1/me over HTTP through the real
/// pipeline, with the profile store kept in memory so no Cosmos DB emulator is
/// needed.
/// </summary>
public sealed class MeEndpointTests : IDisposable
{
    private const string ProjectId = "demo-gifto";

    private readonly InMemoryUserStore _store = new();
    private readonly MeApiFactory _factory;

    public MeEndpointTests()
    {
        _factory = new MeApiFactory(_store);
    }

    public void Dispose() => _factory.Dispose();

    [Fact]
    public async Task Get_OnboardedAccount_ReturnsTheProfileAndAnETag_WithoutAuthUid()
    {
        var (client, id) = OnboardedClient();

        var response = await client.GetAsync("/v1/me");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Equal(id, body.RootElement.GetProperty("id").GetString());
        Assert.Equal("marie@example.com", body.RootElement.GetProperty("email").GetString());
        Assert.Equal(JsonValueKind.Null, body.RootElement.GetProperty("displayName").ValueKind);
        Assert.False(body.RootElement.TryGetProperty("authUid", out _));
        Assert.Equal(JsonValueKind.Null, body.RootElement.GetProperty("defaultCurrency").ValueKind);
        Assert.Equal(4, body.RootElement.EnumerateObject().Count());
        Assert.StartsWith("\"", response.Headers.ETag?.Tag);
        Assert.True(response.Headers.CacheControl?.NoStore);
    }

    [Fact]
    public async Task Get_NeverOnboarded_Returns403OnboardingRequired()
    {
        using var client = ClientFor(NewAuthUid());

        var response = await client.GetAsync("/v1/me");

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("onboarding_required", await ProblemCode(response));
    }

    [Fact]
    public async Task Get_ProfileBeingDeleted_Returns403OnboardingRequired()
    {
        var authUid = NewAuthUid();
        _store.Seed(Profile(authUid, status: "deleting"));
        using var client = ClientFor(authUid);

        var response = await client.GetAsync("/v1/me");

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("onboarding_required", await ProblemCode(response));
    }

    [Fact]
    public async Task Get_WithoutToken_Returns401()
    {
        using var client = _factory.CreateClient();

        var response = await client.GetAsync("/v1/me");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Get_WithAnInvalidToken_Returns401()
    {
        using var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", "not-a-token");

        var response = await client.GetAsync("/v1/me");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Patch_Marie_SavesIt_AndTheNextGetReturnsItWithTheNewETag()
    {
        var (client, id) = OnboardedClient();
        var etag = await ETagOf(client);

        var response = await Patch(client, "{\"displayName\":\"Marie\"}", etag);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Equal("Marie", body.RootElement.GetProperty("displayName").GetString());
        var newETag = response.Headers.ETag?.Tag;
        Assert.NotNull(newETag);
        Assert.NotEqual(etag, newETag);

        var get = await client.GetAsync("/v1/me");
        using var after = JsonDocument.Parse(await get.Content.ReadAsStringAsync());
        Assert.Equal("Marie", after.RootElement.GetProperty("displayName").GetString());
        Assert.Equal(newETag, get.Headers.ETag?.Tag);
        Assert.Equal("Marie", _store.Document(id)!.DisplayName);
    }

    [Fact]
    public async Task Patch_TrimsAndNormalizesToNfc()
    {
        var (client, id) = OnboardedClient();

        var response = await Patch(client, "{\"displayName\":\"  E\\u0301loi\\u0308se  \"}", await ETagOf(client));

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("\u00C9lo\u00EFse", _store.Document(id)!.DisplayName);
    }

    [Theory]
    [InlineData(50, HttpStatusCode.OK)]
    [InlineData(51, HttpStatusCode.BadRequest)]
    public async Task Patch_FiftyCharactersAreAccepted_FiftyOneAreRefused(int length, HttpStatusCode expected)
    {
        var (client, _) = OnboardedClient();

        var response = await Patch(client, JsonSerializer.Serialize(new { displayName = new string('a', length) }), await ETagOf(client));

        Assert.Equal(expected, response.StatusCode);
        if (expected == HttpStatusCode.BadRequest)
        {
            Assert.Equal("too_long", await ProblemReason(response));
        }
    }

    [Fact]
    public async Task Patch_FiftyDecomposedAccents_AreAcceptedAndStoredInNfc()
    {
        var (client, id) = OnboardedClient();
        var fifty = string.Concat(Enumerable.Repeat("e\u0301", 50));

        var response = await Patch(client, JsonSerializer.Serialize(new { displayName = fifty }), await ETagOf(client));

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal(50, _store.Document(id)!.DisplayName!.Length);
    }

    [Fact]
    public async Task Patch_FiftyCharactersWithAFamilyEmoji_AreAccepted_FiftyOneRefused()
    {
        var (client, _) = OnboardedClient();
        var family = "\U0001F468\u200D\U0001F469\u200D\U0001F467";
        var fifty = new string('a', 48) + " " + family;

        var accepted = await Patch(client, JsonSerializer.Serialize(new { displayName = fifty }), await ETagOf(client));
        var refused = await Patch(client, JsonSerializer.Serialize(new { displayName = "a" + fifty }), await ETagOf(client));

        Assert.Equal(HttpStatusCode.OK, accepted.StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, refused.StatusCode);
        Assert.Equal("too_long", await ProblemReason(refused));
    }

    [Theory]
    [InlineData("{\"displayName\":\"\"}", "empty")]
    [InlineData("{\"displayName\":\"   \"}", "empty")]
    [InlineData("{\"displayName\":null}", "required")]
    [InlineData("{}", "required")]
    [InlineData("{\"displayName\":42}", "required")]
    [InlineData("{\"displayName\":\"Ma\\nrie\"}", "invalid_characters")]
    [InlineData("{\"displayName\":\"Marie\\t\"}", "invalid_characters")]
    [InlineData("{\"displayName\":\"Marie\\u202E\"}", "invalid_characters")]
    [InlineData("not json", "required")]
    public async Task Patch_InvalidBody_Returns400ValidationError_AndWritesNothing(string body, string reason)
    {
        var (client, id) = OnboardedClient();

        var response = await Patch(client, body, await ETagOf(client));

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("validation_error", await ProblemCode(response));
        Assert.Equal(reason, await ProblemReason(response));
        Assert.Null(_store.Document(id)!.DisplayName);
    }

    [Fact]
    public async Task Patch_HtmlLikeName_IsStoredLiterally()
    {
        var (client, id) = OnboardedClient();

        var response = await Patch(client, "{\"displayName\":\"<b>Marie</b>\"}", await ETagOf(client));

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("<b>Marie</b>", _store.Document(id)!.DisplayName);
    }

    [Fact]
    public async Task Patch_WithoutIfMatch_Returns428_AndWritesNothing()
    {
        var (client, id) = OnboardedClient();

        var response = await Patch(client, "{\"displayName\":\"Marie\"}", ifMatch: null);

        Assert.Equal((HttpStatusCode)428, response.StatusCode);
        Assert.Equal("precondition_required", await ProblemCode(response));
        Assert.Null(_store.Document(id)!.DisplayName);
    }

    [Theory]
    [InlineData("\"stale\"")]
    [InlineData("*")]
    public async Task Patch_WithAStaleOrStarIfMatch_Returns412_AndKeepsTheStoredName(string ifMatch)
    {
        var (client, id) = OnboardedClient();
        Assert.Equal(HttpStatusCode.OK, (await Patch(client, "{\"displayName\":\"Marie\"}", await ETagOf(client))).StatusCode);

        var response = await Patch(client, "{\"displayName\":\"Other\"}", ifMatch);

        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Equal("precondition_failed", await ProblemCode(response));
        Assert.Equal("Marie", _store.Document(id)!.DisplayName);
    }

    [Fact]
    public async Task Patch_TwiceWithTheSameETag_TheSecondReturns412()
    {
        var (client, id) = OnboardedClient();
        var etag = await ETagOf(client);

        var first = await Patch(client, "{\"displayName\":\"Marie\"}", etag);
        var second = await Patch(client, "{\"displayName\":\"Lucie\"}", etag);

        Assert.Equal(HttpStatusCode.OK, first.StatusCode);
        Assert.Equal(HttpStatusCode.PreconditionFailed, second.StatusCode);
        Assert.Equal("Marie", _store.Document(id)!.DisplayName);
    }

    [Fact]
    public async Task Patch_WhenAnotherWriteLandsBetweenTheReadAndTheReplace_Returns412()
    {
        var (client, id) = OnboardedClient();
        var etag = await ETagOf(client);
        _store.BeforeReplace = () => _store.Touch(id);

        var response = await Patch(client, "{\"displayName\":\"Marie\"}", etag);

        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Null(_store.Document(id)!.DisplayName);
    }

    [Fact]
    public async Task Patch_NeverOnboarded_Returns403OnboardingRequired_AndCreatesNothing()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid);

        var response = await Patch(client, "{\"displayName\":\"Marie\"}", "\"any\"");

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("onboarding_required", await ProblemCode(response));
        Assert.Null(_store.Document(UserIds.ForAuthUid(authUid)));
    }

    [Fact]
    public async Task Patch_WithoutToken_Returns401()
    {
        using var client = _factory.CreateClient();

        var response = await Patch(client, "{\"displayName\":\"Marie\"}", "\"any\"");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Patch_LeavesTheOtherFieldsOfTheProfileUnchanged()
    {
        var (client, id) = OnboardedClient();
        var before = _store.Document(id)!;

        await Patch(client, "{\"displayName\":\"Marie\"}", await ETagOf(client));

        var after = _store.Document(id)!;
        Assert.Equal(before with { DisplayName = "Marie" }, after);
    }

    [Fact]
    public async Task Currency_CanBeSetAndChanged_WithoutChangingDisplayName()
    {
        var (client, id) = OnboardedClient();
        Assert.Equal(HttpStatusCode.OK, (await Patch(client, "{\"displayName\":\"Marie\"}", await ETagOf(client))).StatusCode);
        var initial = await ETagOf(client);
        var first = await PutCurrency(client, "{\"currency\":\"cad\"}", initial);
        Assert.Equal(HttpStatusCode.OK, first.StatusCode);
        using var firstBody = JsonDocument.Parse(await first.Content.ReadAsStringAsync());
        Assert.Equal("CAD", firstBody.RootElement.GetProperty("defaultCurrency").GetString());
        Assert.Equal("Marie", firstBody.RootElement.GetProperty("displayName").GetString());
        var next = first.Headers.ETag!.Tag;
        Assert.NotEqual(initial, next);
        Assert.Equal(HttpStatusCode.PreconditionFailed, (await PutCurrency(client, "{\"currency\":\"EUR\"}", initial)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await PutCurrency(client, "{\"currency\":\"EUR\"}", next)).StatusCode);
        Assert.Equal("EUR", _store.Document(id)!.DefaultCurrency);
        Assert.Equal(HttpStatusCode.OK, (await Patch(client, "{\"displayName\":\"Lucie\"}", await ETagOf(client))).StatusCode);
        var get = await client.GetAsync("/v1/me");
        using var body = JsonDocument.Parse(await get.Content.ReadAsStringAsync());
        Assert.Equal("EUR", body.RootElement.GetProperty("defaultCurrency").GetString());
        Assert.Equal("Lucie", body.RootElement.GetProperty("displayName").GetString());
    }

    [Theory]
    [InlineData("{}")]
    [InlineData("{\"currency\":null}")]
    [InlineData("{\"currency\":\"ZZZ\"}")]
    [InlineData("{\"currency\":\"123\"}")]
    public async Task Currency_InvalidCode_IsRejectedWithoutWriting(string body)
    {
        var (client, id) = OnboardedClient();
        var response = await PutCurrency(client, body, await ETagOf(client));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Null(_store.Document(id)!.DefaultCurrency);
    }

    [Fact]
    public async Task Currency_RequiresAuthenticationAndCurrentETag()
    {
        var (client, _) = OnboardedClient();
        Assert.Equal((HttpStatusCode)428, (await PutCurrency(client, "{\"currency\":\"CAD\"}", null)).StatusCode);
        using var anonymous = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await PutCurrency(anonymous, "{\"currency\":\"CAD\"}", "\"v1\"")).StatusCode);
    }

    [Fact]
    public async Task Currency_ConcurrentProfileChangeIsNotOverwritten()
    {
        var (client, id) = OnboardedClient();
        var etag = await ETagOf(client);
        _store.BeforeReplace = () => _store.Touch(id);
        var response = await PutCurrency(client, "{\"currency\":\"CAD\"}", etag);
        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Null(_store.Document(id)!.DefaultCurrency);
    }

    [Fact]
    public void LegacyUserDocumentWithoutCurrency_RemainsReadable()
    {
        const string json = """
            {"id":"id","authUid":"uid","email":"a@example.com","displayName":null,
             "ageAttestedAt":"2026-01-01T00:00:00Z","termsVersion":"v1","privacyVersion":"v1",
             "createdAt":"2026-01-01T00:00:00Z","status":"active"}
            """;
        var user = JsonSerializer.Deserialize<UserDocument>(json, new JsonSerializerOptions(JsonSerializerDefaults.Web));
        Assert.NotNull(user);
        Assert.Null(user.DefaultCurrency);
    }

    private (HttpClient Client, string Id) OnboardedClient()
    {
        var authUid = NewAuthUid();
        var profile = Profile(authUid);
        _store.Seed(profile);
        return (ClientFor(authUid), profile.Id);
    }

    private static UserDocument Profile(string authUid, string status = "active") => new(
        Id: UserIds.ForAuthUid(authUid),
        AuthUid: authUid,
        Email: "marie@example.com",
        DisplayName: null,
        AgeAttestedAt: new DateTimeOffset(2026, 12, 9, 12, 0, 0, TimeSpan.Zero),
        TermsVersion: "draft-2026-12-09",
        PrivacyVersion: "draft-2026-12-09",
        CreatedAt: new DateTimeOffset(2026, 12, 9, 12, 0, 0, TimeSpan.Zero),
        Status: status);

    private HttpClient ClientFor(string authUid)
    {
        var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer",
            UnsignedTokens.EmailAccount(ProjectId, authUid, "Marie@Example.com", emailVerified: true));
        return client;
    }

    private static Task<HttpResponseMessage> Patch(HttpClient client, string body, string? ifMatch)
    {
        var request = new HttpRequestMessage(HttpMethod.Patch, "/v1/me")
        {
            Content = new StringContent(body, Encoding.UTF8, "application/json"),
        };
        if (ifMatch is not null)
        {
            request.Headers.TryAddWithoutValidation("If-Match", ifMatch);
        }

        return client.SendAsync(request);
    }

    private static Task<HttpResponseMessage> PutCurrency(HttpClient client, string body, string? ifMatch)
    {
        var request = new HttpRequestMessage(HttpMethod.Put, "/v1/me/currency")
        {
            Content = new StringContent(body, Encoding.UTF8, "application/json"),
        };
        if (ifMatch is not null)
        {
            request.Headers.TryAddWithoutValidation("If-Match", ifMatch);
        }
        return client.SendAsync(request);
    }

    private static async Task<string> ETagOf(HttpClient client)
    {
        var response = await client.GetAsync("/v1/me");
        return response.Headers.ETag?.Tag ?? "";
    }

    private static string NewAuthUid() => $"test-{Guid.NewGuid():N}";

    private static async Task<string?> ProblemCode(HttpResponseMessage response) => await ProblemField(response, "code");

    private static async Task<string?> ProblemReason(HttpResponseMessage response) => await ProblemField(response, "reason");

    private static async Task<string?> ProblemField(HttpResponseMessage response, string field)
    {
        using var problem = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return problem.RootElement.TryGetProperty(field, out var value) ? value.GetString() : null;
    }

    private sealed class MeApiFactory : WebApplicationFactory<Program>
    {
        private readonly InMemoryUserStore _store;

        public MeApiFactory(InMemoryUserStore store)
        {
            _store = store;
        }

        protected override IHost CreateHost(IHostBuilder builder)
        {
            builder.UseEnvironment("Development");
            builder.ConfigureHostConfiguration(config =>
            {
                config.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Auth:Issuer"] = $"https://securetoken.google.com/{ProjectId}",
                    ["Auth:Audience"] = ProjectId,
                    ["Auth:ProjectId"] = ProjectId,
                    ["FIREBASE_AUTH_EMULATOR_HOST"] = "127.0.0.1:9099",
                });
            });

            return base.CreateHost(builder);
        }

        protected override void ConfigureWebHost(IWebHostBuilder builder)
        {
            builder.ConfigureServices(services => services.Replace(ServiceDescriptor.Singleton<IUserStore>(_store)));
        }
    }
}

/// <summary>Profiles in memory, with an ETag that changes on every write, like Cosmos DB.</summary>
internal sealed class InMemoryUserStore : IUserStore
{
    private readonly Dictionary<string, (UserDocument User, string ETag)> _users = new();
    private int _version;

    public Action? BeforeReplace { get; set; }

    public Task<bool> TryCreateAsync(UserDocument user, CancellationToken cancellationToken)
    {
        if (_users.ContainsKey(user.Id))
        {
            return Task.FromResult(false);
        }

        _users[user.Id] = (user, NextETag());
        return Task.FromResult(true);
    }

    public Task<StoredUser?> FindAsync(string id, CancellationToken cancellationToken) =>
        Task.FromResult(_users.TryGetValue(id, out var stored) ? new StoredUser(stored.User, stored.ETag) : null);

    public Task<StoredUser?> TryReplaceAsync(UserDocument user, string ifMatchETag, CancellationToken cancellationToken)
    {
        var hook = BeforeReplace;
        BeforeReplace = null;
        hook?.Invoke();

        if (!_users.TryGetValue(user.Id, out var stored) || stored.ETag != ifMatchETag)
        {
            return Task.FromResult<StoredUser?>(null);
        }

        var etag = NextETag();
        _users[user.Id] = (user, etag);
        return Task.FromResult<StoredUser?>(new StoredUser(user, etag));
    }

    public void Seed(UserDocument user) => _users[user.Id] = (user, NextETag());

    public void Remove(string id) => _users.Remove(id);

    public UserDocument? Document(string id) => _users.TryGetValue(id, out var stored) ? stored.User : null;

    public void Touch(string id) => _users[id] = (_users[id].User, NextETag());

    private string NextETag() => $"\"v{++_version}\"";
}
