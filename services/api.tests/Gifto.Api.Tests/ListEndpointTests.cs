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
/// Tests for GET and POST /v1/lists and PATCH /v1/lists/{listId},
/// over HTTP through the real pipeline, with the profile and list stores kept
/// in memory so no Cosmos DB emulator is needed.
/// </summary>
public sealed class ListEndpointTests : IDisposable
{
    private const string ProjectId = "demo-gifto";
    private static readonly string Family = "\U0001F468\u200D\U0001F469\u200D\U0001F467";

    private readonly InMemoryUserStore _users = new();
    private readonly InMemoryListStore _lists = new();
    private readonly TestClock _clock = new();
    private readonly ListsApiFactory _factory;

    public ListEndpointTests()
    {
        _factory = new ListsApiFactory(_users, _lists, _clock);
    }

    public void Dispose() => _factory.Dispose();

    // GET /v1/lists

    [Fact]
    public async Task Get_NoLists_ReturnsAnEmptyCollection_AndNoStore()
    {
        var (client, _) = OnboardedClient();

        var response = await client.GetAsync("/v1/lists");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Empty(body.RootElement.GetProperty("items").EnumerateArray());
        Assert.True(response.Headers.CacheControl?.NoStore);
    }

    [Fact]
    public async Task Get_ReturnsTheCallersActiveLists_OldestFirst_WithTheirFields()
    {
        var (client, owner) = OnboardedClient();
        var newer = _lists.Seed(List(owner, "Anniversaire", At(2)));
        var older = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        _lists.Seed(List(owner, "Supprim\u00E9e", At(0), status: "deleting"));
        _lists.Seed(List(UserIds.ForAuthUid(NewAuthUid()), "Autre", At(0)));

        var items = await Items(client);

        Assert.Equal([older.Id, newer.Id], items.Select(item => item.GetProperty("id").GetString()));
        var first = items[0];
        Assert.Equal("No\u00EBl", first.GetProperty("name").GetString());
        Assert.Equal(At(1), first.GetProperty("createdAt").GetDateTimeOffset());
        Assert.Equal(At(1), first.GetProperty("updatedAt").GetDateTimeOffset());
        Assert.Equal(ListETag.For(older.Id, "No\u00EBl", At(1)), first.GetProperty("etag").GetString());
        Assert.Equal(5, first.EnumerateObject().Count());
    }

    [Fact]
    public async Task Get_ListsCreatedAtTheSameTime_AreOrderedById()
    {
        var (client, owner) = OnboardedClient();
        var a = _lists.Seed(List(owner, "A", At(1)));
        var b = _lists.Seed(List(owner, "B", At(1)));

        var ids = (await Items(client)).Select(item => item.GetProperty("id").GetString()!).ToList();

        Assert.Equal(new[] { a.Id, b.Id }.Order(StringComparer.Ordinal), ids);
    }

    [Fact]
    public async Task Get_NeverOnboarded_Returns403OnboardingRequired()
    {
        using var client = ClientFor(NewAuthUid());

        var response = await client.GetAsync("/v1/lists");

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("onboarding_required", await ProblemField(response, "code"));
    }

    [Fact]
    public async Task Get_WithoutToken_Returns401()
    {
        using var client = _factory.CreateClient();

        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/v1/lists")).StatusCode);
    }

    // POST /v1/lists

    [Fact]
    public async Task Post_Noel_CreatesAPrivateActiveList_WithLocationAndETag()
    {
        var (client, owner) = OnboardedClient();

        var response = await Post(client, "{\"name\":\"No\u00EBl\"}");

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var id = body.RootElement.GetProperty("id").GetString()!;
        Assert.True(Guid.TryParseExact(id, "D", out _));
        Assert.Equal(id, id.ToLowerInvariant());
        Assert.Equal($"/v1/lists/{id}", response.Headers.Location?.OriginalString);
        Assert.Equal("No\u00EBl", body.RootElement.GetProperty("name").GetString());
        var etag = body.RootElement.GetProperty("etag").GetString();
        Assert.Equal(etag, response.Headers.ETag?.Tag);
        Assert.StartsWith("\"l1-", etag);
        Assert.Equal(body.RootElement.GetProperty("createdAt").GetDateTimeOffset(), body.RootElement.GetProperty("updatedAt").GetDateTimeOffset());

        var stored = _lists.Document(id)!;
        Assert.Equal(id, stored.ListId);
        Assert.Equal("list", stored.Type);
        Assert.Equal(owner, stored.OwnerId);
        Assert.Equal("No\u00EBl", stored.Name);
        Assert.Empty(stored.Grants);
        Assert.Equal("active", stored.Status);
        Assert.Equal(stored.CreatedAt, stored.UpdatedAt);
        Assert.Equal(_clock.Now, stored.CreatedAt);
    }

    [Fact]
    public async Task Post_NoelThenAnniversaire_GetReturnsExactlyThoseTwo_InThatOrder()
    {
        var (client, _) = OnboardedClient();

        Assert.Equal(HttpStatusCode.Created, (await Post(client, "{\"name\":\"No\u00EBl\"}")).StatusCode);
        _clock.Advance(TimeSpan.FromMinutes(1));
        Assert.Equal(HttpStatusCode.Created, (await Post(client, "{\"name\":\"Anniversaire\"}")).StatusCode);

        var names = (await Items(client)).Select(item => item.GetProperty("name").GetString());
        Assert.Equal(["No\u00EBl", "Anniversaire"], names);
    }

    [Fact]
    public async Task Post_ADuplicateName_IsAllowed()
    {
        var (client, _) = OnboardedClient();

        var first = await Post(client, "{\"name\":\"No\u00EBl\"}");
        var second = await Post(client, "{\"name\":\"No\u00EBl\"}");

        Assert.Equal(HttpStatusCode.Created, first.StatusCode);
        Assert.Equal(HttpStatusCode.Created, second.StatusCode);
        Assert.Equal(2, (await Items(client)).Count);
    }

    [Theory]
    [InlineData(80, HttpStatusCode.Created)]
    [InlineData(81, HttpStatusCode.BadRequest)]
    public async Task Post_EightyCharactersAreAccepted_EightyOneAreRefused(int length, HttpStatusCode expected)
    {
        var (client, _) = OnboardedClient();

        var response = await Post(client, JsonSerializer.Serialize(new { name = new string('a', length) }));

        Assert.Equal(expected, response.StatusCode);
        if (expected == HttpStatusCode.BadRequest)
        {
            Assert.Equal("too_long", await ProblemField(response, "reason"));
        }
    }

    [Fact]
    public async Task Post_EightyDecomposedAccents_AreAcceptedAndStoredInNfc()
    {
        var (client, _) = OnboardedClient();

        var response = await Post(client, JsonSerializer.Serialize(new { name = string.Concat(Enumerable.Repeat("e\u0301", 80)) }));

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        Assert.Equal(new string('\u00E9', 80), _lists.All.Single().Name);
    }

    [Fact]
    public async Task Post_EightyCharactersWithAFamilyEmoji_AreAccepted_EightyOneRefused()
    {
        var (client, _) = OnboardedClient();
        var eighty = new string('a', 78) + " " + Family;

        var accepted = await Post(client, JsonSerializer.Serialize(new { name = eighty }));
        var refused = await Post(client, JsonSerializer.Serialize(new { name = "a" + eighty }));

        Assert.Equal(HttpStatusCode.Created, accepted.StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, refused.StatusCode);
        Assert.Equal("too_long", await ProblemField(refused, "reason"));
    }

    [Fact]
    public async Task Post_TrimsTheName()
    {
        var (client, _) = OnboardedClient();

        var response = await Post(client, "{\"name\":\"  No\u00EBl  \"}");

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        Assert.Equal("No\u00EBl", _lists.All.Single().Name);
    }

    [Theory]
    [InlineData("{\"name\":\"\"}", "empty")]
    [InlineData("{\"name\":\"   \"}", "empty")]
    [InlineData("{\"name\":null}", "required")]
    [InlineData("{}", "required")]
    [InlineData("{\"name\":42}", "required")]
    [InlineData("[\"No\u00EBl\"]", "required")]
    [InlineData("not json", "required")]
    [InlineData("{\"name\":\"No\\ne\u0308l\"}", "invalid_characters")]
    [InlineData("{\"name\":\"No\u00EBl\\t\"}", "invalid_characters")]
    [InlineData("{\"name\":\"No\u00EBl\\u202E\"}", "invalid_characters")]
    public async Task Post_InvalidBody_Returns400ValidationError_AndCreatesNothing(string body, string reason)
    {
        var (client, _) = OnboardedClient();

        var response = await Post(client, body);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("validation_error", await ProblemField(response, "code"));
        Assert.Equal(reason, await ProblemField(response, "reason"));
        Assert.Empty(_lists.All);
    }

    [Fact]
    public async Task Post_With50ActiveLists_Returns409ListLimitReached_AndCreatesNothing()
    {
        var (client, owner) = OnboardedClient();
        for (var i = 0; i < 50; i++)
        {
            _lists.Seed(List(owner, $"Liste {i}", At(i)));
        }

        var response = await Post(client, "{\"name\":\"Une de trop\"}");

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("list_limit_reached", await ProblemField(response, "code"));
        Assert.Equal(50, _lists.All.Count);
    }

    [Fact]
    public async Task Post_With49ActiveAndOneDeletingList_CreatesTheList()
    {
        var (client, owner) = OnboardedClient();
        for (var i = 0; i < 49; i++)
        {
            _lists.Seed(List(owner, $"Liste {i}", At(i)));
        }

        _lists.Seed(List(owner, "Supprim\u00E9e", At(60), status: "deleting"));
        _lists.Seed(List(UserIds.ForAuthUid(NewAuthUid()), "Autre", At(0)));

        Assert.Equal(HttpStatusCode.Created, (await Post(client, "{\"name\":\"La 50e\"}")).StatusCode);
    }

    [Fact]
    public async Task Post_NeverOnboarded_Returns403OnboardingRequired_BeforeTheBodyIsChecked()
    {
        using var client = ClientFor(NewAuthUid());

        var response = await Post(client, "{\"name\":\"\"}");

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("onboarding_required", await ProblemField(response, "code"));
        Assert.Empty(_lists.All);
    }

    [Fact]
    public async Task Post_WithoutToken_Returns401()
    {
        using var client = _factory.CreateClient();

        Assert.Equal(HttpStatusCode.Unauthorized, (await Post(client, "{\"name\":\"No\u00EBl\"}")).StatusCode);
    }

    // PATCH /v1/lists/{listId}

    [Fact]
    public async Task Patch_RenamesTheList_AndChangesOnlyItsNameUpdatedAtAndETag()
    {
        var (client, _) = OnboardedClient();
        await Post(client, "{\"name\":\"No\u00EBl\"}");
        _clock.Advance(TimeSpan.FromMinutes(1));
        await Post(client, "{\"name\":\"Anniversaire\"}");
        var before = await Items(client);
        var noel = before[0];
        var id = noel.GetProperty("id").GetString()!;
        var storedBefore = _lists.Document(id)!;
        _clock.Advance(TimeSpan.FromMinutes(1));

        var response = await Patch(client, id, "{\"name\":\"  No\u00EBl 2026 \"}", noel.GetProperty("etag").GetString());

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Equal(id, body.RootElement.GetProperty("id").GetString());
        Assert.Equal("No\u00EBl 2026", body.RootElement.GetProperty("name").GetString());
        var etag = body.RootElement.GetProperty("etag").GetString();
        Assert.Equal(etag, response.Headers.ETag?.Tag);
        Assert.NotEqual(noel.GetProperty("etag").GetString(), etag);
        Assert.Equal(_clock.Now, body.RootElement.GetProperty("updatedAt").GetDateTimeOffset());

        var storedAfter = _lists.Document(id)!;
        Assert.Equal(storedBefore with { Name = "No\u00EBl 2026", UpdatedAt = _clock.Now }, storedAfter);

        var after = await Items(client);
        Assert.Equal([id, before[1].GetProperty("id").GetString()], after.Select(item => item.GetProperty("id").GetString()));
        Assert.Equal("No\u00EBl 2026", after[0].GetProperty("name").GetString());
        Assert.Equal(etag, after[0].GetProperty("etag").GetString());
    }

    [Theory]
    [InlineData("{\"name\":\"\"}", "empty")]
    [InlineData("{\"name\":null}", "required")]
    [InlineData("{\"name\":\"No\u00EBl\\u202E\"}", "invalid_characters")]
    public async Task Patch_InvalidBody_Returns400ValidationError_AndWritesNothing(string body, string reason)
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));

        var response = await Patch(client, list.Id, body, ETagOf(list));

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal(reason, await ProblemField(response, "reason"));
        Assert.Equal("No\u00EBl", _lists.Document(list.Id)!.Name);
    }

    [Fact]
    public async Task Patch_EightyOneCharacters_Returns400TooLong()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));

        var response = await Patch(client, list.Id, JsonSerializer.Serialize(new { name = new string('a', 81) }), ETagOf(list));

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("too_long", await ProblemField(response, "reason"));
    }

    [Fact]
    public async Task Patch_WithoutIfMatch_Returns428_ForAnyId_AndWritesNothing()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));

        var known = await Patch(client, list.Id, "{\"name\":\"Autre\"}", ifMatch: null);
        var unknown = await Patch(client, Guid.NewGuid().ToString("D"), "{\"name\":\"Autre\"}", ifMatch: null);

        Assert.Equal((HttpStatusCode)428, known.StatusCode);
        Assert.Equal("precondition_required", await ProblemField(known, "code"));
        Assert.Equal((HttpStatusCode)428, unknown.StatusCode);
        Assert.Equal("No\u00EBl", _lists.Document(list.Id)!.Name);
    }

    [Theory]
    [InlineData("\"stale\"")]
    [InlineData("*")]
    public async Task Patch_WithAStaleOrStarIfMatch_Returns412_AndKeepsTheName(string ifMatch)
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));

        var response = await Patch(client, list.Id, "{\"name\":\"Autre\"}", ifMatch);

        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Equal("precondition_failed", await ProblemField(response, "code"));
        Assert.Equal("No\u00EBl", _lists.Document(list.Id)!.Name);
    }

    [Fact]
    public async Task Patch_TwiceWithTheSameETag_TheSecondReturns412()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var etag = ETagOf(list);

        var first = await Patch(client, list.Id, "{\"name\":\"No\u00EBl 2026\"}", etag);
        _clock.Advance(TimeSpan.FromMinutes(1));
        var second = await Patch(client, list.Id, "{\"name\":\"No\u00EBl 2027\"}", etag);

        Assert.Equal(HttpStatusCode.OK, first.StatusCode);
        Assert.Equal(HttpStatusCode.PreconditionFailed, second.StatusCode);
        Assert.Equal("No\u00EBl 2026", _lists.Document(list.Id)!.Name);
    }

    [Fact]
    public async Task Patch_WhenAnotherWriteLandsBetweenTheReadAndTheReplace_Returns412()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        _lists.BeforeReplace = () => _lists.Touch(list.Id);

        var response = await Patch(client, list.Id, "{\"name\":\"Autre\"}", ETagOf(list));

        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Equal("No\u00EBl", _lists.Document(list.Id)!.Name);
    }

    [Fact]
    public async Task Patch_WhenTheListIsDeletedBetweenTheReadAndTheReplace_Returns404()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        _lists.BeforeReplace = () => _lists.Remove(list.Id);

        var response = await Patch(client, list.Id, "{\"name\":\"Autre\"}", ETagOf(list));

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.Equal("not_found", await ProblemField(response, "code"));
    }

    [Fact]
    public async Task Patch_AnotherPersonsList_Returns404_EvenWithAStaleIfMatch_AndLeavesItUnchanged()
    {
        var (client, _) = OnboardedClient();
        var other = _lists.Seed(List(UserIds.ForAuthUid(NewAuthUid()), "Autre", At(1)));

        var current = await Patch(client, other.Id, "{\"name\":\"Vol\u00E9e\"}", ETagOf(other));
        var stale = await Patch(client, other.Id, "{\"name\":\"Vol\u00E9e\"}", "\"stale\"");

        Assert.Equal(HttpStatusCode.NotFound, current.StatusCode);
        Assert.Equal("not_found", await ProblemField(current, "code"));
        Assert.Equal(HttpStatusCode.NotFound, stale.StatusCode);
        Assert.Equal(other, _lists.Document(other.Id));
    }

    [Fact]
    public async Task Patch_UnknownMalformedOrDeletingList_Returns404()
    {
        var (client, owner) = OnboardedClient();
        var deleting = _lists.Seed(List(owner, "Supprim\u00E9e", At(1), status: "deleting"));
        var wish = _lists.Seed(List(owner, "Un souhait", At(2)) with { Type = "wish" });

        foreach (var id in new[] { Guid.NewGuid().ToString("D"), "not-a-uuid", deleting.Id, wish.Id })
        {
            var response = await Patch(client, id, "{\"name\":\"Autre\"}", "\"any\"");
            Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
            Assert.Equal("not_found", await ProblemField(response, "code"));
        }

        Assert.Equal("Supprim\u00E9e", _lists.Document(deleting.Id)!.Name);
        Assert.Equal("Un souhait", _lists.Document(wish.Id)!.Name);
    }

    [Fact]
    public async Task Patch_At50Lists_StillRenames()
    {
        var (client, owner) = OnboardedClient();
        ListDocument? first = null;
        for (var i = 0; i < 50; i++)
        {
            var seeded = _lists.Seed(List(owner, $"Liste {i}", At(i)));
            first ??= seeded;
        }

        var response = await Patch(client, first!.Id, "{\"name\":\"Renomm\u00E9e\"}", ETagOf(first));

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task Patch_NeverOnboarded_Returns403OnboardingRequired()
    {
        using var client = ClientFor(NewAuthUid());

        var response = await Patch(client, Guid.NewGuid().ToString("D"), "{\"name\":\"Autre\"}", "\"any\"");

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("onboarding_required", await ProblemField(response, "code"));
    }

    [Fact]
    public async Task Patch_WithoutToken_Returns401()
    {
        using var client = _factory.CreateClient();

        var response = await Patch(client, Guid.NewGuid().ToString("D"), "{\"name\":\"Autre\"}", "\"any\"");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    // Helpers

    private static DateTimeOffset At(int minutes) => new DateTimeOffset(2026, 12, 20, 12, 0, 0, TimeSpan.Zero).AddMinutes(minutes);

    private static ListDocument List(string ownerId, string name, DateTimeOffset createdAt, string status = "active")
    {
        var id = Guid.NewGuid().ToString("D");
        return new ListDocument(id, id, "list", ownerId, name, [], status, createdAt, createdAt);
    }

    private static string ETagOf(ListDocument list) => ListETag.For(list.Id, list.Name, list.UpdatedAt);

    private (HttpClient Client, string Id) OnboardedClient()
    {
        var authUid = NewAuthUid();
        var id = UserIds.ForAuthUid(authUid);
        _users.Seed(new UserDocument(
            Id: id,
            AuthUid: authUid,
            Email: "marie@example.com",
            DisplayName: null,
            AgeAttestedAt: At(0),
            TermsVersion: "draft-2026-12-09",
            PrivacyVersion: "draft-2026-12-09",
            CreatedAt: At(0),
            Status: "active"));
        return (ClientFor(authUid), id);
    }

    private HttpClient ClientFor(string authUid)
    {
        var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer",
            UnsignedTokens.EmailAccount(ProjectId, authUid, "Marie@Example.com", emailVerified: true));
        return client;
    }

    private static Task<HttpResponseMessage> Post(HttpClient client, string body) =>
        client.PostAsync("/v1/lists", new StringContent(body, Encoding.UTF8, "application/json"));

    private static Task<HttpResponseMessage> Patch(HttpClient client, string listId, string body, string? ifMatch)
    {
        var request = new HttpRequestMessage(HttpMethod.Patch, $"/v1/lists/{listId}")
        {
            Content = new StringContent(body, Encoding.UTF8, "application/json"),
        };
        if (ifMatch is not null)
        {
            request.Headers.TryAddWithoutValidation("If-Match", ifMatch);
        }

        return client.SendAsync(request);
    }

    private static async Task<List<JsonElement>> Items(HttpClient client)
    {
        var response = await client.GetAsync("/v1/lists");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return [.. body.RootElement.GetProperty("items").EnumerateArray().Select(item => item.Clone())];
    }

    private static string NewAuthUid() => $"test-{Guid.NewGuid():N}";

    private static async Task<string?> ProblemField(HttpResponseMessage response, string field)
    {
        using var problem = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return problem.RootElement.TryGetProperty(field, out var value) ? value.GetString() : null;
    }

    private sealed class ListsApiFactory(InMemoryUserStore users, InMemoryListStore lists, TimeProvider clock)
        : WebApplicationFactory<Program>
    {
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
            builder.ConfigureServices(services =>
            {
                services.Replace(ServiceDescriptor.Singleton<IUserStore>(users));
                services.Replace(ServiceDescriptor.Singleton<IListStore>(lists));
                services.Replace(ServiceDescriptor.Singleton(clock));
            });
        }
    }
}

internal sealed class TestClock : TimeProvider
{
    public DateTimeOffset Now { get; private set; } = new(2026, 12, 25, 22, 10, 3, 512, TimeSpan.Zero);

    public override DateTimeOffset GetUtcNow() => Now;

    public void Advance(TimeSpan by) => Now += by;
}

/// <summary>Lists in memory, with a Cosmos-like _etag that changes on every write.</summary>
internal sealed class InMemoryListStore : IListStore
{
    private readonly Dictionary<string, (ListDocument List, string ETag)> _lists = new();
    private int _version;

    public Task<IReadOnlyList<StoredList>> ListActiveGrantedToAsync(string viewerId, CancellationToken cancellationToken) =>
        Task.FromResult<IReadOnlyList<StoredList>>(_lists.Values
            .Where(s => s.List.Type == "list" && s.List.Status == "active" && s.List.Grants.Contains(viewerId))
            .Select(s => new StoredList(s.List, s.ETag)).ToList());

    public Action? BeforeReplace { get; set; }

    public IReadOnlyList<ListDocument> All => [.. _lists.Values.Select(stored => stored.List)];

    public Task<IReadOnlyList<StoredList>> ListActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken) =>
        Task.FromResult<IReadOnlyList<StoredList>>(
        [
            .. _lists.Values
                .Where(stored => IsActiveListOf(stored.List, ownerId))
                .Select(stored => new StoredList(stored.List, stored.ETag)),
        ]);

    public Task<int> CountActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken) =>
        Task.FromResult(_lists.Values.Count(stored => IsActiveListOf(stored.List, ownerId)));

    public Task<StoredList?> FindAsync(string listId, CancellationToken cancellationToken) =>
        Task.FromResult(_lists.TryGetValue(listId, out var stored) ? new StoredList(stored.List, stored.ETag) : null);

    public Task<StoredList> CreateAsync(ListDocument list, CancellationToken cancellationToken)
    {
        var etag = NextETag();
        _lists[list.Id] = (list, etag);
        return Task.FromResult(new StoredList(list, etag));
    }

    public Task<ListReplaceOutcome> TryReplaceAsync(ListDocument list, string ifMatchETag, CancellationToken cancellationToken)
    {
        var hook = BeforeReplace;
        BeforeReplace = null;
        hook?.Invoke();

        if (!_lists.TryGetValue(list.Id, out var stored))
        {
            return Task.FromResult(new ListReplaceOutcome(null, NotFound: true));
        }

        if (stored.ETag != ifMatchETag)
        {
            return Task.FromResult(new ListReplaceOutcome(null, NotFound: false));
        }

        var etag = NextETag();
        _lists[list.Id] = (list, etag);
        return Task.FromResult(new ListReplaceOutcome(new StoredList(list, etag), NotFound: false));
    }

    public Task<IReadOnlyList<string>> ListChildIdsAsync(string listId, CancellationToken cancellationToken) =>
        Task.FromResult<IReadOnlyList<string>>([]);

    public Task DeleteManyAsync(string listId, IReadOnlyList<string> ids, CancellationToken cancellationToken) =>
        Task.CompletedTask;

    public Task DeleteIfExistsAsync(string listId, string id, CancellationToken cancellationToken)
    {
        _lists.Remove(id);
        return Task.CompletedTask;
    }

    public ListDocument Seed(ListDocument list)
    {
        _lists[list.Id] = (list, NextETag());
        return list;
    }

    public ListDocument? Document(string id) => _lists.TryGetValue(id, out var stored) ? stored.List : null;

    public void Touch(string id) => _lists[id] = (_lists[id].List, NextETag());

    public void Remove(string id) => _lists.Remove(id);

    private static bool IsActiveListOf(ListDocument list, string ownerId) =>
        list.Type == "list" && list.OwnerId == ownerId && list.Status == "active";

    private string NextETag() => $"\"cosmos-v{++_version}\"";
}
