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
/// Tests for GET /v1/lists/{listId} and POST/PATCH/DELETE /v1/lists/{listId}/wishes
/// over HTTP through the real pipeline with in-memory stores.
/// </summary>
public sealed class WishEndpointTests : IDisposable
{
    private const string ProjectId = "demo-gifto";
    private static readonly string Family = "\U0001F468\u200D\U0001F469\u200D\U0001F467\u200D\U0001F466";

    private readonly InMemoryUserStore _users = new();
    private readonly InMemoryListStore _lists = new();
    private readonly InMemoryWishStore _wishes = new();
    private readonly TestClock _clock = new();
    private readonly WishesApiFactory _factory;

    public WishEndpointTests()
    {
        _factory = new WishesApiFactory(_users, _lists, _wishes, _clock);
    }

    public void Dispose() => _factory.Dispose();

    // GET /v1/lists/{listId}

    [Fact]
    public async Task GetDetail_EmptyList_Returns200WithEmptyWishesListETagAndDetailETagHeader()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));

        var response = await client.GetAsync($"/v1/lists/{list.Id}");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.True(response.Headers.CacheControl?.NoStore);
        var headerETag = response.Headers.ETag?.Tag;
        Assert.Equal(ListDetailETag.For(list.Id, "No\u00EBl", At(1), []), headerETag);

        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var root = body.RootElement;
        Assert.Equal(list.Id, root.GetProperty("id").GetString());
        Assert.Equal("No\u00EBl", root.GetProperty("name").GetString());
        Assert.Equal(At(1), root.GetProperty("createdAt").GetDateTimeOffset());
        Assert.Equal(At(1), root.GetProperty("updatedAt").GetDateTimeOffset());
        Assert.Equal(ListETag.For(list.Id, "No\u00EBl", At(1)), root.GetProperty("etag").GetString());
        Assert.Empty(root.GetProperty("wishes").EnumerateArray());
        Assert.Equal(6, root.EnumerateObject().Count());
    }

    [Fact]
    public async Task GetDetail_ReturnsWishesOldestFirst_WithNullOrStringNotes_AndNoReservationField()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var newer = _wishes.Seed(Wish(list.Id, "Tasse", null, At(3)));
        var older = _wishes.Seed(Wish(list.Id, "Livre de cuisine", "\u00E9dition 2026", At(2)));

        var response = await client.GetAsync($"/v1/lists/{list.Id}");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var wishes = body.RootElement.GetProperty("wishes").EnumerateArray().ToList();

        Assert.Equal([older.Id, newer.Id], wishes.Select(w => w.GetProperty("id").GetString()));
        Assert.Equal("Livre de cuisine", wishes[0].GetProperty("name").GetString());
        Assert.Equal("\u00E9dition 2026", wishes[0].GetProperty("notes").GetString());
        Assert.Equal(WishETag.For(older.Id, older.Name, older.Notes, older.UpdatedAt), wishes[0].GetProperty("etag").GetString());
        Assert.Equal(8, wishes[0].EnumerateObject().Count());
        Assert.Equal(JsonValueKind.Null, wishes[0].GetProperty("amount").ValueKind);
        Assert.Empty(wishes[0].GetProperty("links").EnumerateArray());
        Assert.Equal(JsonValueKind.Null, wishes[1].GetProperty("notes").ValueKind);
    }

    [Fact]
    public async Task GetDetail_ForeignUnknownMalformedOrDeletingList_ReturnsUniform404()
    {
        var (client, owner) = OnboardedClient();
        var foreign = _lists.Seed(List(UserIds.ForAuthUid(NewAuthUid()), "Autre", At(1)));
        var deleting = _lists.Seed(List(owner, "Supprim\u00E9e", At(1), status: "deleting"));

        var responses = await Task.WhenAll(
            client.GetAsync($"/v1/lists/{foreign.Id}"),
            client.GetAsync($"/v1/lists/{Guid.NewGuid():D}"),
            client.GetAsync("/v1/lists/not-a-guid"),
            client.GetAsync($"/v1/lists/{deleting.Id}"));

        var bodies = new List<string>();
        foreach (var response in responses)
        {
            Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
            using var doc = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
            var root = doc.RootElement;
            Assert.Equal("not_found", root.GetProperty("code").GetString());
            bodies.Add($"{root.GetProperty("type")}|{root.GetProperty("title")}|{root.GetProperty("status")}|{root.GetProperty("detail")}|{root.GetProperty("code")}");
        }

        Assert.Single(bodies.Distinct(StringComparer.Ordinal));
    }

    [Fact]
    public async Task GetDetail_RequiresAuthAndActiveProfile()
    {
        using var anonymous = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonymous.GetAsync($"/v1/lists/{Guid.NewGuid():D}")).StatusCode);

        using var noProfile = ClientFor(NewAuthUid());
        var forbidden = await noProfile.GetAsync($"/v1/lists/{Guid.NewGuid():D}");
        Assert.Equal(HttpStatusCode.Forbidden, forbidden.StatusCode);
        Assert.Equal("onboarding_required", await ProblemField(forbidden, "code"));
    }

    [Fact]
    public async Task GetDetail_BlindOwnerInvariant_ReservationDoesNotChangeBodyOrETag()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var wish = _wishes.Seed(Wish(list.Id, "Livre", "note", At(2)));

        var before = await client.GetAsync($"/v1/lists/{list.Id}");
        var beforeBody = await before.Content.ReadAsStringAsync();
        var beforeETag = before.Headers.ETag?.Tag;

        _wishes.SeedReservation(list.Id, wish.Id);

        var after = await client.GetAsync($"/v1/lists/{list.Id}");
        var afterBody = await after.Content.ReadAsStringAsync();
        var afterETag = after.Headers.ETag?.Tag;

        Assert.Equal(beforeBody, afterBody);
        Assert.Equal(beforeETag, afterETag);
    }

    // POST /v1/lists/{listId}/wishes

    [Fact]
    public void WishDocument_LegacyJsonWithoutLinksCanBeRead()
    {
        var stored = JsonSerializer.Deserialize<WishDocument>(
            """{"id":"id","listId":"list","type":"wish","name":"Livre","notes":null,"createdAt":"2026-01-01T00:00:00Z","updatedAt":"2026-01-01T00:00:00Z"}""",
            new JsonSerializerOptions(JsonSerializerDefaults.Web));
        Assert.NotNull(stored);
        Assert.Null(stored.Links);
        Assert.Null(stored.Amount);
    }

    [Fact]
    public void WishDocument_AmountRoundTripsUsingCosmosSerializerOptions()
    {
        var options = new JsonSerializerOptions(JsonSerializerDefaults.Web);
        var original = Wish("list", "Livre", null, At(1)) with { Amount = new WishAmount(12340, "KWD") };
        var json = JsonSerializer.Serialize(original, options);
        var restored = JsonSerializer.Deserialize<WishDocument>(json, options);
        Assert.Equal(original.Amount, restored?.Amount);
        Assert.Contains("\"tenThousandths\":12340", json);
        Assert.DoesNotContain("minorUnits", json);
    }

    [Fact]
    public void WishDocument_UnpublishedHundredthsDoNotSilentlyDeserializeAsZero()
    {
        const string preview = """{"id":"id","listId":"list","type":"wish","name":"Livre","notes":null,"createdAt":"2026-01-01T00:00:00Z","updatedAt":"2026-01-01T00:00:00Z","amount":{"minorUnits":4000,"currency":"CAD"}}""";
        Assert.Throws<JsonException>(() => JsonSerializer.Deserialize<WishDocument>(preview, new JsonSerializerOptions(JsonSerializerDefaults.Web)));
    }

    [Fact]
    public async Task Amount_DefaultOverridePreferenceChangeLegacyUpdateAndClear()
    {
        var (client, owner) = OnboardedClient();
        var user = (await _users.FindAsync(owner, CancellationToken.None))!;
        _users.Seed(user.User with { DefaultCurrency = "CAD" });
        var list = _lists.Seed(List(owner, "Noel", At(1)));
        var wish = _wishes.Seed(Wish(list.Id, "Livre", null, At(1)));
        var before = await client.GetAsync($"/v1/lists/{list.Id}");
        var initialTag = WishETag.For(wish.Id, wish.Name, wish.Notes, wish.UpdatedAt);

        using var add = PatchRequest(list.Id, wish.Id, initialTag, new { name = "Livre", amount = new { tenThousandths = 400000 } });
        var added = await client.SendAsync(add);
        Assert.Equal(HttpStatusCode.OK, added.StatusCode);
        using var addedBody = JsonDocument.Parse(await added.Content.ReadAsStringAsync());
        var addedAmount = addedBody.RootElement.GetProperty("amount");
        Assert.Equal(400000, addedAmount.GetProperty("tenThousandths").GetInt64());
        Assert.Equal("CAD", addedAmount.GetProperty("currency").GetString());
        var addedTag = addedBody.RootElement.GetProperty("etag").GetString()!;
        Assert.NotEqual(initialTag, addedTag);
        var after = await client.GetAsync($"/v1/lists/{list.Id}");
        Assert.NotEqual(before.Headers.ETag, after.Headers.ETag);

        using var currency = new HttpRequestMessage(HttpMethod.Put, "/v1/me/currency") { Content = JsonBody(new { currency = "EUR" }) };
        currency.Headers.TryAddWithoutValidation("If-Match", "\"u\"");
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(currency)).StatusCode);
        var unchanged = await client.GetAsync($"/v1/lists/{list.Id}");
        using var unchangedBody = JsonDocument.Parse(await unchanged.Content.ReadAsStringAsync());
        Assert.Equal("CAD", unchangedBody.RootElement.GetProperty("wishes")[0].GetProperty("amount").GetProperty("currency").GetString());
        Assert.Equal(after.Headers.ETag, unchanged.Headers.ETag);

        using var change = PatchRequest(list.Id, wish.Id, addedTag, new { name = "Livre", amount = new { tenThousandths = 12340, currency = "KWD" } });
        var changed = await client.SendAsync(change);
        Assert.Equal(HttpStatusCode.OK, changed.StatusCode);
        using var changedBody = JsonDocument.Parse(await changed.Content.ReadAsStringAsync());
        Assert.Equal("KWD", changedBody.RootElement.GetProperty("amount").GetProperty("currency").GetString());
        var changedTag = changedBody.RootElement.GetProperty("etag").GetString()!;
        using var stale = PatchRequest(list.Id, wish.Id, addedTag, new { name = "Livre", amount = (object?)null });
        Assert.Equal(HttpStatusCode.PreconditionFailed, (await client.SendAsync(stale)).StatusCode);

        using var legacy = PatchRequest(list.Id, wish.Id, changedTag, new { name = "Livre ancien client" });
        var preserved = await client.SendAsync(legacy);
        using var preservedBody = JsonDocument.Parse(await preserved.Content.ReadAsStringAsync());
        Assert.Equal(12340, preservedBody.RootElement.GetProperty("amount").GetProperty("tenThousandths").GetInt64());
        Assert.Equal("KWD", preservedBody.RootElement.GetProperty("amount").GetProperty("currency").GetString());
        using var clear = PatchRequest(list.Id, wish.Id, preservedBody.RootElement.GetProperty("etag").GetString()!, new { name = "Livre", amount = (object?)null });
        var cleared = await client.SendAsync(clear);
        Assert.Equal(HttpStatusCode.OK, cleared.StatusCode);
        using var clearedBody = JsonDocument.Parse(await cleared.Content.ReadAsStringAsync());
        Assert.Equal(JsonValueKind.Null, clearedBody.RootElement.GetProperty("amount").ValueKind);
        Assert.Null((await _wishes.FindAsync(list.Id, wish.Id, CancellationToken.None))?.Wish.Amount);
    }

    [Theory]
    [InlineData("""{"tenThousandths":-1,"currency":"CAD"}""")]
    [InlineData("""{"tenThousandths":1000000000000,"currency":"CAD"}""")]
    [InlineData("""{"tenThousandths":1.5,"currency":"CAD"}""")]
    [InlineData("""{"tenThousandths":1,"currency":"ZZZ"}""")]
    [InlineData("""{"tenThousandths":"001","currency":"CAD"}""")]
    [InlineData("""{"minorUnits":100,"currency":"CAD"}""")]
    [InlineData("""{"currency":"CAD"}""")]
    public async Task Amount_InvalidInputIsRejected(string amount)
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "Noel", At(1)));
        var response = await client.PostAsync($"/v1/lists/{list.Id}/wishes", RawJson($$"""{"name":"Livre","amount":{{amount}}}"""));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("amount", await ProblemField(response, "field"));
    }

    [Fact]
    public async Task Amount_CreateRequiresCurrencyOrPreferenceAndAcceptsRangeBoundaries()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "Noel", At(1)));
        var missingCurrency = await client.PostAsync($"/v1/lists/{list.Id}/wishes",
            JsonBody(new { name = "Livre", amount = new { tenThousandths = 100 } }));
        Assert.Equal(HttpStatusCode.BadRequest, missingCurrency.StatusCode);
        Assert.Equal("currency_required", await ProblemField(missingCurrency, "reason"));
        foreach (var units in new[] { 0L, WishAmount.MaxTenThousandths })
        {
            var response = await client.PostAsync($"/v1/lists/{list.Id}/wishes",
                JsonBody(new { name = "Livre", amount = new { tenThousandths = units, currency = "JPY" } }));
            Assert.Equal(HttpStatusCode.Created, response.StatusCode);
            using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
            Assert.Equal(units, body.RootElement.GetProperty("amount").GetProperty("tenThousandths").GetInt64());
            Assert.Equal("JPY", body.RootElement.GetProperty("amount").GetProperty("currency").GetString());
        }
    }

    [Fact]
    public async Task Links_RoundTripRemovalAndLegacyUpdatePreservation()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "Noel", At(1)));
        var created = await client.PostAsync(
            $"/v1/lists/{list.Id}/wishes",
            JsonBody(new { name = "Livre", links = new[] { "https://example.com/a", "https://shop.example.org/b" } }));
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var createdBody = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var wishId = createdBody.RootElement.GetProperty("id").GetString()!;
        var etag = createdBody.RootElement.GetProperty("etag").GetString()!;
        Assert.Equal(new[] { "https://example.com/a", "https://shop.example.org/b" },
            createdBody.RootElement.GetProperty("links").EnumerateArray().Select(x => x.GetString()));

        var detailBefore = await client.GetAsync($"/v1/lists/{list.Id}");
        var beforeDetailTag = detailBefore.Headers.ETag?.Tag;
        using var detailBody = JsonDocument.Parse(await detailBefore.Content.ReadAsStringAsync());
        Assert.Equal(new[] { "https://example.com/a", "https://shop.example.org/b" },
            detailBody.RootElement.GetProperty("wishes")[0].GetProperty("links").EnumerateArray().Select(x => x.GetString()));
        using var remove = PatchRequest(list.Id, wishId, etag, new { name = "Livre", links = new[] { "https://shop.example.org/b" } });
        var removed = await client.SendAsync(remove);
        Assert.Equal(HttpStatusCode.OK, removed.StatusCode);
        using var removedBody = JsonDocument.Parse(await removed.Content.ReadAsStringAsync());
        var nextTag = removedBody.RootElement.GetProperty("etag").GetString()!;
        Assert.NotEqual(etag, nextTag);
        Assert.Equal(new[] { "https://shop.example.org/b" },
            removedBody.RootElement.GetProperty("links").EnumerateArray().Select(x => x.GetString()));

        using var legacy = PatchRequest(list.Id, wishId, nextTag, new { name = "Livre" });
        var legacyResponse = await client.SendAsync(legacy);
        using var legacyBody = JsonDocument.Parse(await legacyResponse.Content.ReadAsStringAsync());
        Assert.Equal(HttpStatusCode.OK, legacyResponse.StatusCode);
        Assert.Equal(new[] { "https://shop.example.org/b" },
            legacyBody.RootElement.GetProperty("links").EnumerateArray().Select(x => x.GetString()));
        var detailAfter = await client.GetAsync($"/v1/lists/{list.Id}");
        Assert.NotEqual(beforeDetailTag, detailAfter.Headers.ETag?.Tag);
        using var clear = PatchRequest(list.Id, wishId, legacyBody.RootElement.GetProperty("etag").GetString()!,
            new { name = "Livre", links = Array.Empty<string>() });
        var cleared = await client.SendAsync(clear);
        using var clearedBody = JsonDocument.Parse(await cleared.Content.ReadAsStringAsync());
        Assert.Equal(HttpStatusCode.OK, cleared.StatusCode);
        Assert.Empty(clearedBody.RootElement.GetProperty("links").EnumerateArray());
    }

    [Theory]
    [InlineData("{\"name\":\"Livre\",\"links\":[\"javascript:alert(1)\"]}")]
    [InlineData("{\"name\":\"Livre\",\"links\":[\"not a url\"]}")]
    [InlineData("{\"name\":\"Livre\",\"links\":[1]}")]
    [InlineData("{\"name\":\"Livre\",\"links\":\"https://example.com\"}")]
    public async Task Links_RejectInvalidValues(string payload)
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "Noel", At(1)));
        var response = await client.PostAsync($"/v1/lists/{list.Id}/wishes", RawJson(payload));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("links", await ProblemField(response, "field"));
    }

    [Fact]
    public async Task Links_AcceptMoreThanTenAcrossUnrestrictedSites()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "Noel", At(1)));
        var links = Enumerable.Range(1, 12).Select(i => $"http://shop{i}.example/item").ToArray();
        var response = await client.PostAsync(
            $"/v1/lists/{list.Id}/wishes",
            JsonBody(new { name = "Livre", links }));
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Equal(links, body.RootElement.GetProperty("links").EnumerateArray().Select(x => x.GetString()));
    }

    [Fact]
    public async Task Post_CreatesWishWithNameAndNotes_AndGetReturnsIt()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        _clock.Set(At(5));

        var response = await client.PostAsync(
            $"/v1/lists/{list.Id}/wishes",
            JsonBody(new { name = "  Livre de cuisine  ", notes = "e\u0301dition 2026\r\nReli\u00E9" }));

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var root = body.RootElement;
        var wishId = root.GetProperty("id").GetString()!;
        var etag = root.GetProperty("etag").GetString()!;

        Assert.Equal($"/v1/lists/{list.Id}/wishes/{wishId}", response.Headers.Location?.ToString());
        Assert.Equal(etag, response.Headers.ETag?.Tag);
        Assert.Equal("Livre de cuisine", root.GetProperty("name").GetString());
        Assert.Equal("\u00E9dition 2026\nReli\u00E9", root.GetProperty("notes").GetString());
        Assert.Equal(At(5), root.GetProperty("createdAt").GetDateTimeOffset());
        Assert.Equal(At(5), root.GetProperty("updatedAt").GetDateTimeOffset());

        var stored = await _wishes.FindAsync(list.Id, wishId, CancellationToken.None);
        Assert.NotNull(stored);
        Assert.Equal("wish", stored.Wish.Type);
        Assert.Equal(list.Id, stored.Wish.ListId);

        var detail = await client.GetAsync($"/v1/lists/{list.Id}");
        using var detailDoc = JsonDocument.Parse(await detail.Content.ReadAsStringAsync());
        var wishes = detailDoc.RootElement.GetProperty("wishes").EnumerateArray().ToList();
        Assert.Single(wishes);
        Assert.Equal(wishId, wishes[0].GetProperty("id").GetString());
    }

    [Theory]
    [InlineData("{\"name\":\"Livre\"}")]
    [InlineData("{\"name\":\"Livre\",\"notes\":null}")]
    [InlineData("{\"name\":\"Livre\",\"notes\":\"\"}")]
    [InlineData("{\"name\":\"Livre\",\"notes\":\"  \\n \"}")]
    public async Task Post_AbsentNullOrBlankNotes_StoredAsNull(string payload)
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));

        var response = await client.PostAsync($"/v1/lists/{list.Id}/wishes", RawJson(payload));

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Equal(JsonValueKind.Null, body.RootElement.GetProperty("notes").ValueKind);
    }

    [Fact]
    public async Task Post_ValidatesNameAndNotesLimitsAndCharacters()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));

        Assert.Equal(HttpStatusCode.Created, (await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = new string('a', 120) }))).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = string.Concat(Enumerable.Repeat(Family, 120)) }))).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = "Note max", notes = new string('n', 1000) }))).StatusCode);

        var nameTooLong = await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = new string('a', 121) }));
        Assert.Equal(HttpStatusCode.BadRequest, nameTooLong.StatusCode);
        Assert.Equal("name", await ProblemField(nameTooLong, "field"));
        Assert.Equal("too_long", await ProblemField(nameTooLong, "reason"));

        var nameEmpty = await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = "   " }));
        Assert.Equal(HttpStatusCode.BadRequest, nameEmpty.StatusCode);
        Assert.Equal("name", await ProblemField(nameEmpty, "field"));
        Assert.Equal("empty", await ProblemField(nameEmpty, "reason"));

        var nameMissing = await client.PostAsync($"/v1/lists/{list.Id}/wishes", RawJson("{}"));
        Assert.Equal(HttpStatusCode.BadRequest, nameMissing.StatusCode);
        Assert.Equal("name", await ProblemField(nameMissing, "field"));
        Assert.Equal("required", await ProblemField(nameMissing, "reason"));

        var nameBadChar = await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = "a\nb" }));
        Assert.Equal(HttpStatusCode.BadRequest, nameBadChar.StatusCode);
        Assert.Equal("name", await ProblemField(nameBadChar, "field"));
        Assert.Equal("invalid_characters", await ProblemField(nameBadChar, "reason"));

        var notesTooLong = await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = "Ok", notes = new string('n', 1001) }));
        Assert.Equal(HttpStatusCode.BadRequest, notesTooLong.StatusCode);
        Assert.Equal("notes", await ProblemField(notesTooLong, "field"));
        Assert.Equal("too_long", await ProblemField(notesTooLong, "reason"));

        var notesTab = await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = "Ok", notes = "a\tb" }));
        Assert.Equal(HttpStatusCode.BadRequest, notesTab.StatusCode);
        Assert.Equal("notes", await ProblemField(notesTab, "field"));
        Assert.Equal("invalid_characters", await ProblemField(notesTab, "reason"));

        var notesNumber = await client.PostAsync($"/v1/lists/{list.Id}/wishes", RawJson("{\"name\":\"Ok\",\"notes\":123}"));
        Assert.Equal(HttpStatusCode.BadRequest, notesNumber.StatusCode);
        Assert.Equal("notes", await ProblemField(notesNumber, "field"));
        Assert.Equal("required", await ProblemField(notesNumber, "reason"));
    }

    [Fact]
    public async Task Post_At200Wishes_Returns409WishLimitReached_And199Succeeds()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        for (var i = 0; i < 199; i++)
        {
            _wishes.Seed(Wish(list.Id, $"Souhait {i}", null, At(1).AddSeconds(i)));
        }

        var ok = await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = "Souhait 200" }));
        Assert.Equal(HttpStatusCode.Created, ok.StatusCode);

        var conflict = await client.PostAsync($"/v1/lists/{list.Id}/wishes", JsonBody(new { name = "Souhait 201" }));
        Assert.Equal(HttpStatusCode.Conflict, conflict.StatusCode);
        Assert.Equal("wish_limit_reached", await ProblemField(conflict, "code"));
        Assert.Equal(200, await _wishes.CountAsync(list.Id, CancellationToken.None));
    }

    [Fact]
    public async Task Post_ForeignListReturns404_AndValidatesBodyBeforeCheckingList()
    {
        var (client, _) = OnboardedClient();
        var foreign = _lists.Seed(List(UserIds.ForAuthUid(NewAuthUid()), "Autre", At(1)));

        var notFound = await client.PostAsync($"/v1/lists/{foreign.Id}/wishes", JsonBody(new { name = "Livre" }));
        Assert.Equal(HttpStatusCode.NotFound, notFound.StatusCode);

        var badRequest = await client.PostAsync($"/v1/lists/{foreign.Id}/wishes", JsonBody(new { name = "" }));
        Assert.Equal(HttpStatusCode.BadRequest, badRequest.StatusCode);
    }

    // PATCH /v1/lists/{listId}/wishes/{wishId}

    [Fact]
    public async Task Patch_UpdatesNameAndClearsNotes_KeepingPositionAndReservation()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var first = _wishes.Seed(Wish(list.Id, "Livre de cuisine", "\u00E9dition 2026", At(2)));
        var second = _wishes.Seed(Wish(list.Id, "Tasse", null, At(3)));
        _wishes.SeedReservation(list.Id, first.Id);
        var etag = WishETag.For(first.Id, first.Name, first.Notes, first.UpdatedAt);
        _clock.Set(At(10));

        using var request = new HttpRequestMessage(HttpMethod.Patch, $"/v1/lists/{list.Id}/wishes/{first.Id}")
        {
            Content = JsonBody(new { name = "Livre de p\u00E2tisserie" }),
        };
        request.Headers.TryAddWithoutValidation("If-Match", etag);

        var response = await client.SendAsync(request);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var root = body.RootElement;
        Assert.Equal("Livre de p\u00E2tisserie", root.GetProperty("name").GetString());
        Assert.Equal(JsonValueKind.Null, root.GetProperty("notes").ValueKind);
        Assert.Equal(At(2), root.GetProperty("createdAt").GetDateTimeOffset());
        Assert.Equal(At(10), root.GetProperty("updatedAt").GetDateTimeOffset());
        var newETag = root.GetProperty("etag").GetString()!;
        Assert.NotEqual(etag, newETag);
        Assert.Equal(newETag, response.Headers.ETag?.Tag);
        Assert.True(_wishes.HasReservation(list.Id, first.Id));

        var detail = await client.GetAsync($"/v1/lists/{list.Id}");
        using var detailDoc = JsonDocument.Parse(await detail.Content.ReadAsStringAsync());
        Assert.Equal([first.Id, second.Id], detailDoc.RootElement.GetProperty("wishes").EnumerateArray().Select(w => w.GetProperty("id").GetString()));
    }

    [Fact]
    public async Task Patch_EnforcesIfMatch428And412()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var wish = _wishes.Seed(Wish(list.Id, "Livre", null, At(2)));
        var etag = WishETag.For(wish.Id, wish.Name, wish.Notes, wish.UpdatedAt);

        var noHeader = await client.PatchAsync($"/v1/lists/{list.Id}/wishes/{wish.Id}", JsonBody(new { name = "B" }));
        Assert.Equal(HttpStatusCode.PreconditionRequired, noHeader.StatusCode);
        Assert.Equal("precondition_required", await ProblemField(noHeader, "code"));

        using var wildcard = PatchRequest(list.Id, wish.Id, "*", new { name = "B" });
        Assert.Equal(HttpStatusCode.PreconditionFailed, (await client.SendAsync(wildcard)).StatusCode);

        using var stale = PatchRequest(list.Id, wish.Id, "\"w1-stale\"", new { name = "B" });
        Assert.Equal(HttpStatusCode.PreconditionFailed, (await client.SendAsync(stale)).StatusCode);

        _clock.Set(At(5));
        using var firstEdit = PatchRequest(list.Id, wish.Id, etag, new { name = "B" });
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(firstEdit)).StatusCode);

        using var secondEdit = PatchRequest(list.Id, wish.Id, etag, new { name = "C" });
        Assert.Equal(HttpStatusCode.PreconditionFailed, (await client.SendAsync(secondEdit)).StatusCode);
    }

    [Fact]
    public async Task Patch_UnknownForeignMalformedOrListIdAsWishId_Returns404EvenWithStaleETag()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var foreign = _lists.Seed(List(UserIds.ForAuthUid(NewAuthUid()), "Autre", At(1)));
        var foreignWish = _wishes.Seed(Wish(foreign.Id, "Livre", null, At(2)));

        foreach (var (lId, wId) in new[]
        {
            (foreign.Id, foreignWish.Id),
            (list.Id, Guid.NewGuid().ToString("D")),
            (list.Id, list.Id),
            ("bad", Guid.NewGuid().ToString("D")),
            (list.Id, "bad"),
        })
        {
            using var req = PatchRequest(lId, wId, "\"w1-stale\"", new { name = "B" });
            var response = await client.SendAsync(req);
            Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
            Assert.Equal("not_found", await ProblemField(response, "code"));
        }
    }

    // DELETE /v1/lists/{listId}/wishes/{wishId}

    [Fact]
    public async Task Delete_RemovesWishAndReservation_AndSecondDeleteReturns404()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var reserved = _wishes.Seed(Wish(list.Id, "Livre r\u00E9serv\u00E9", null, At(2)));
        var unreserved = _wishes.Seed(Wish(list.Id, "Livre libre", null, At(3)));
        _wishes.SeedReservation(list.Id, reserved.Id);

        var etag = WishETag.For(reserved.Id, reserved.Name, reserved.Notes, reserved.UpdatedAt);
        using var deleteReserved = new HttpRequestMessage(HttpMethod.Delete, $"/v1/lists/{list.Id}/wishes/{reserved.Id}");
        deleteReserved.Headers.TryAddWithoutValidation("If-Match", etag);
        var res1 = await client.SendAsync(deleteReserved);

        var res2 = await client.DeleteAsync($"/v1/lists/{list.Id}/wishes/{unreserved.Id}");
        var res3 = await client.DeleteAsync($"/v1/lists/{list.Id}/wishes/{reserved.Id}");

        Assert.Equal(HttpStatusCode.NoContent, res1.StatusCode);
        Assert.Equal("", await res1.Content.ReadAsStringAsync());
        Assert.Equal(HttpStatusCode.NoContent, res2.StatusCode);
        Assert.Equal("", await res2.Content.ReadAsStringAsync());
        Assert.Equal(HttpStatusCode.NotFound, res3.StatusCode);
        Assert.False(_wishes.HasReservation(list.Id, reserved.Id));

        var detail = await client.GetAsync($"/v1/lists/{list.Id}");
        using var detailDoc = JsonDocument.Parse(await detail.Content.ReadAsStringAsync());
        Assert.Empty(detailDoc.RootElement.GetProperty("wishes").EnumerateArray());
    }

    [Fact]
    public async Task Delete_StaleIfMatchReturns412AndKeepsWish_ForeignReturns404AndKeepsWish()
    {
        var (client, owner) = OnboardedClient();
        var list = _lists.Seed(List(owner, "No\u00EBl", At(1)));
        var wish = _wishes.Seed(Wish(list.Id, "Livre", null, At(2)));
        var foreign = _lists.Seed(List(UserIds.ForAuthUid(NewAuthUid()), "Autre", At(1)));
        var foreignWish = _wishes.Seed(Wish(foreign.Id, "Autre", null, At(2)));

        using var stale = new HttpRequestMessage(HttpMethod.Delete, $"/v1/lists/{list.Id}/wishes/{wish.Id}");
        stale.Headers.TryAddWithoutValidation("If-Match", "\"w1-stale\"");
        Assert.Equal(HttpStatusCode.PreconditionFailed, (await client.SendAsync(stale)).StatusCode);
        Assert.NotNull(await _wishes.FindAsync(list.Id, wish.Id, CancellationToken.None));

        Assert.Equal(HttpStatusCode.NotFound, (await client.DeleteAsync($"/v1/lists/{foreign.Id}/wishes/{foreignWish.Id}")).StatusCode);
        Assert.NotNull(await _wishes.FindAsync(foreign.Id, foreignWish.Id, CancellationToken.None));
    }

    private (HttpClient Client, string UserId) OnboardedClient()
    {
        var authUid = NewAuthUid();
        var userId = UserIds.ForAuthUid(authUid);
        _users.Seed(new UserDocument(
            Id: userId,
            AuthUid: authUid,
            Email: "marie@example.com",
            DisplayName: null,
            AgeAttestedAt: At(0),
            TermsVersion: "draft-2026-12-09",
            PrivacyVersion: "draft-2026-12-09",
            CreatedAt: At(0),
            Status: "active"));
        return (ClientFor(authUid), userId);
    }

    private HttpClient ClientFor(string authUid)
    {
        var client = _factory.CreateClient();
        var token = UnsignedTokens.EmailAccount(ProjectId, authUid, "marie@example.com", emailVerified: true);
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
        return client;
    }

    private static HttpRequestMessage PatchRequest(string listId, string wishId, string ifMatch, object payload)
    {
        var req = new HttpRequestMessage(HttpMethod.Patch, $"/v1/lists/{listId}/wishes/{wishId}")
        {
            Content = JsonBody(payload),
        };
        req.Headers.TryAddWithoutValidation("If-Match", ifMatch);
        return req;
    }

    private static StringContent JsonBody(object payload) =>
        new(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json");

    private static StringContent RawJson(string json) =>
        new(json, Encoding.UTF8, "application/json");

    private static async Task<string?> ProblemField(HttpResponseMessage response, string field)
    {
        using var doc = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return doc.RootElement.TryGetProperty(field, out var value) ? value.GetString() : null;
    }

    private static string NewAuthUid() => "uid-" + Guid.NewGuid().ToString("N");

    private static DateTimeOffset At(int minutes) => new(2026, 12, 25, 23, minutes, 0, TimeSpan.Zero);

    private static ListDocument List(string ownerId, string name, DateTimeOffset at, string status = "active")
    {
        var id = Guid.NewGuid().ToString("D");
        return new ListDocument(id, id, "list", ownerId, name, [], status, at, at);
    }

    private static WishDocument Wish(string listId, string name, string? notes, DateTimeOffset at) =>
        new(Guid.NewGuid().ToString("D"), listId, "wish", name, notes, at, at);

    private sealed class WishesApiFactory(
        IUserStore users,
        IListStore lists,
        IWishStore wishes,
        TimeProvider clock) : WebApplicationFactory<Program>
    {
        protected override void ConfigureWebHost(IWebHostBuilder builder)
        {
            builder.UseEnvironment(Environments.Development);
            builder.ConfigureAppConfiguration((_, config) =>
            {
                config.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Auth:ProjectId"] = ProjectId,
                    ["Auth:Issuer"] = $"https://securetoken.google.com/{ProjectId}",
                    ["Auth:Audience"] = ProjectId,
                    ["FIREBASE_AUTH_EMULATOR_HOST"] = "127.0.0.1:9099",
                });
            });
            builder.ConfigureServices(services =>
            {
                services.RemoveAll<IUserStore>();
                services.RemoveAll<IListStore>();
                services.RemoveAll<IWishStore>();
                services.RemoveAll<TimeProvider>();
                services.AddSingleton(users);
                services.AddSingleton(lists);
                services.AddSingleton(wishes);
                services.AddSingleton(clock);
            });
        }
    }

    private sealed class TestClock : TimeProvider
    {
        private DateTimeOffset _now = At(1);
        public void Set(DateTimeOffset now) => _now = now;
        public override DateTimeOffset GetUtcNow() => _now;
    }

    private sealed class InMemoryUserStore : IUserStore
    {
        private readonly Dictionary<string, UserDocument> _users = [];
        public void Seed(UserDocument user) => _users[user.Id] = user;

        public Task<StoredUser?> FindAsync(string userId, CancellationToken cancellationToken) =>
            Task.FromResult(_users.TryGetValue(userId, out var user) ? new StoredUser(user, "\"u\"") : null);

        public Task<bool> TryCreateAsync(UserDocument user, CancellationToken cancellationToken)
        {
            if (_users.ContainsKey(user.Id))
            {
                return Task.FromResult(false);
            }

            _users[user.Id] = user;
            return Task.FromResult(true);
        }

        public Task<StoredUser?> TryReplaceAsync(UserDocument user, string ifMatchETag, CancellationToken cancellationToken)
        {
            _users[user.Id] = user;
            return Task.FromResult<StoredUser?>(new StoredUser(user, "\"u2\""));
        }
    }

    private sealed class InMemoryListStore : IListStore
    {
        private readonly Dictionary<string, StoredList> _lists = [];
        private int _version;

        public Task<IReadOnlyList<StoredList>> ListActiveGrantedToAsync(string viewerId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<StoredList>>(_lists.Values
                .Where(s => s.List.Type == "list" && s.List.Status == "active" && s.List.Grants.Contains(viewerId)).ToList());

        public ListDocument Seed(ListDocument list)
        {
            _lists[list.Id] = new StoredList(list, NextETag());
            return list;
        }

        public Task<IReadOnlyList<StoredList>> ListActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<StoredList>>(
                _lists.Values.Where(s => s.List.OwnerId == ownerId && s.List.Type == "list" && s.List.Status == "active").ToList());

        public Task<int> CountActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken) =>
            Task.FromResult(_lists.Values.Count(s => s.List.OwnerId == ownerId && s.List.Type == "list" && s.List.Status == "active"));

        public Task<StoredList?> FindAsync(string listId, CancellationToken cancellationToken) =>
            Task.FromResult(_lists.TryGetValue(listId, out var stored) ? stored : null);

        public Task<StoredList> CreateAsync(ListDocument list, CancellationToken cancellationToken)
        {
            var stored = new StoredList(list, NextETag());
            _lists[list.Id] = stored;
            return Task.FromResult(stored);
        }

        public Task<ListReplaceOutcome> TryReplaceAsync(ListDocument list, string ifMatchETag, CancellationToken cancellationToken)
        {
            if (!_lists.TryGetValue(list.Id, out var current))
            {
                return Task.FromResult(new ListReplaceOutcome(null, NotFound: true));
            }

            if (current.ETag != ifMatchETag)
            {
                return Task.FromResult(new ListReplaceOutcome(null, NotFound: false));
            }

            var replaced = new StoredList(list, NextETag());
            _lists[list.Id] = replaced;
            return Task.FromResult(new ListReplaceOutcome(replaced, NotFound: false));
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

        private string NextETag() => $"\"l-{Interlocked.Increment(ref _version)}\"";
    }

    private sealed class InMemoryWishStore : IWishStore
    {
        private readonly Dictionary<(string ListId, string WishId), StoredWish> _wishes = [];
        private readonly HashSet<(string ListId, string WishId)> _reservations = [];
        private int _version;

        public WishDocument Seed(WishDocument wish)
        {
            _wishes[(wish.ListId, wish.Id)] = new StoredWish(wish, NextETag());
            return wish;
        }

        public void SeedReservation(string listId, string wishId) => _reservations.Add((listId, wishId));

        public bool HasReservation(string listId, string wishId) => _reservations.Contains((listId, wishId));

        public Task<IReadOnlyList<StoredWish>> ListAsync(string listId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<StoredWish>>(
                _wishes.Values.Where(s => s.Wish.ListId == listId && s.Wish.Type == "wish").ToList());

        public Task<int> CountAsync(string listId, CancellationToken cancellationToken) =>
            Task.FromResult(_wishes.Values.Count(s => s.Wish.ListId == listId && s.Wish.Type == "wish"));

        public Task<StoredWish?> FindAsync(string listId, string wishId, CancellationToken cancellationToken) =>
            Task.FromResult(_wishes.TryGetValue((listId, wishId), out var stored) ? stored : null);

        public Task<StoredWish> CreateAsync(WishDocument wish, CancellationToken cancellationToken)
        {
            var stored = new StoredWish(wish, NextETag());
            _wishes[(wish.ListId, wish.Id)] = stored;
            return Task.FromResult(stored);
        }

        public Task<WishReplaceOutcome> TryReplaceAsync(WishDocument wish, string ifMatchETag, CancellationToken cancellationToken)
        {
            if (!_wishes.TryGetValue((wish.ListId, wish.Id), out var current))
            {
                return Task.FromResult(new WishReplaceOutcome(null, NotFound: true));
            }

            if (current.ETag != ifMatchETag)
            {
                return Task.FromResult(new WishReplaceOutcome(null, NotFound: false));
            }

            var replaced = new StoredWish(wish, NextETag());
            _wishes[(wish.ListId, wish.Id)] = replaced;
            return Task.FromResult(new WishReplaceOutcome(replaced, NotFound: false));
        }

        public Task<bool> DeleteWithReservationAsync(string listId, string wishId, CancellationToken cancellationToken)
        {
            if (!_wishes.Remove((listId, wishId)))
            {
                return Task.FromResult(false);
            }

            _reservations.Remove((listId, wishId));
            return Task.FromResult(true);
        }

        private string NextETag() => $"\"w-{Interlocked.Increment(ref _version)}\"";
    }
}
