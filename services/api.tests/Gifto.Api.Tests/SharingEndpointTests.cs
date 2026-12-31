using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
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

public sealed class SharingEndpointTests : IDisposable
{
    private const string Project = "demo-gifto";
    private readonly InMemoryUserStore _users = new();
    private readonly InMemoryRelationshipStore _relationships = new();
    private readonly SharingListStore _lists = new();
    private readonly SharingWishStore _wishes = new();
    private readonly SharingReservationStore _reservations = new();
    private readonly SharingPurchaseStore _purchases;
    private readonly SharingReportStore _reports = new();
    private readonly MemoryEventStore _events = new();
    private readonly MemoryEventPollStore _polls;
    private readonly Factory _factory;
    private readonly TestClock _clock = new();

    public SharingEndpointTests()
    {
        _purchases = new SharingPurchaseStore(_lists, _reservations);
        _polls = new MemoryEventPollStore(_events);
        _factory = new Factory(_users, _relationships, _lists, _wishes, _reservations, _reports, _purchases, _events, _polls, _clock);
    }
    public void Dispose() => _factory.Dispose();
    private static string Id(string uid) => UserIds.ForAuthUid(uid);
    private HttpClient Client(string uid, bool verified = true, string? email = null)
    {
        _users.Seed(new UserDocument(Id(uid), uid, "stale-profile@example.com", uid,
            _clock.Now, "draft-2026-12-09", "draft-2026-12-09", _clock.Now, "active"));
        var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer",
            UnsignedTokens.EmailAccount(Project, uid, email ?? $"{uid}@example.com", verified));
        return client;
    }

    private async Task Connect(HttpClient owner, HttpClient recipient, string uid, string senderUid = "owner")
    {
        Assert.Equal(HttpStatusCode.Created, (await owner.PostAsJsonAsync("/v1/invitations", new { email = $"{uid}@example.com" })).StatusCode);
        using var inbox = JsonDocument.Parse(await recipient.GetStringAsync("/v1/invitations"));
        var invitation = Assert.Single(inbox.RootElement.GetProperty("items").EnumerateArray());
        Assert.Equal(HttpStatusCode.NoContent, (await recipient.PostAsJsonAsync("/v1/invitations/accept",
            new { fromEmail = $"{senderUid}@example.com", invitationId = invitation.GetProperty("invitationId").GetString() })).StatusCode);
    }

    private ListDocument List(string name = "Anniversaire", string status = "active", string owner = "owner")
    {
        var id = Guid.NewGuid().ToString("D");
        var list = new ListDocument(id, id, "list", Id(owner), name, [], status, _clock.Now, _clock.Now);
        _lists.Seed(list);
        _wishes.Items[id] = [new WishDocument(Guid.NewGuid().ToString("D"), id, "wish", "Livre",
            "Édition française", _clock.Now, _clock.Now, ["https://example.com/livre"])];
        return list;
    }

    private static string ETag(ListDocument list) => ListETag.For(list.Id, list.Name, list.UpdatedAt);

    private async Task Profile(string uid, string? displayName, string status = "active")
    {
        var stored = await _users.FindAsync(Id(uid), default);
        _users.Seed(stored!.User with { DisplayName = displayName, Status = status });
    }
    private static Task<HttpResponseMessage> Change(HttpClient client, ListDocument list, string target, bool share, string? etag)
    {
        var request = new HttpRequestMessage(share ? HttpMethod.Put : HttpMethod.Delete,
            $"/v1/lists/{list.Id}/sharing/{Id(target)}");
        if (etag is not null) request.Headers.TryAddWithoutValidation("If-Match", etag);
        return client.SendAsync(request);
    }

    [Fact]
    public async Task FinalizedDatePollSupportsDrawExclusions()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var created = await owner.PostAsJsonAsync("/v1/event-polls", new
        {
            participantIds = new[] { Id("marie"), Id("alex") },
            options = new[] { "2027-12-06" },
            targetTenThousandths = 0,
            currency = "CAD",
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var body = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = body.RootElement.GetProperty("id").GetString();
        Assert.Equal(HttpStatusCode.NoContent, (await owner.PostAsJsonAsync(
            $"/v1/event-polls/{id}/finalize", new { date = "2027-12-06" })).StatusCode);
        var rules = new { exclusions = new[] { new { giverId = Id("owner"), recipientId = Id("marie") } } };
        Assert.Equal(HttpStatusCode.NoContent, (await owner.PostAsJsonAsync(
            $"/v1/events/{id}/draw-with-exclusions", rules)).StatusCode);
        var draw = await Json(owner, $"/v1/events/{id}/draw");
        Assert.Equal(Id("alex"), draw.GetProperty("recipientId").GetString());
    }

    [Fact]
    public async Task ExcludedDrawRejectsImpossibleOrInvalidRulesAndKeepsAssignmentsPrivate()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var sam = Client("sam");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        await Connect(owner, sam, "sam");
        var created = await owner.PostAsJsonAsync("/v1/events", new
        {
            kind = "exchange",
            beneficiaryId = (string?)null,
            participantIds = new[] { Id("marie"), Id("alex"), Id("sam") },
            date = "2027-03-15",
            targetTenThousandths = 300000,
            currency = "CAD",
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var body = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = body.RootElement.GetProperty("id").GetString();
        var route = $"/v1/events/{id}/draw-with-exclusions";
        var unknown = new { exclusions = new[] { new { giverId = Id("owner"), recipientId = Id("outsider") } } };
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.PostAsJsonAsync(route, unknown)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(route, unknown)).StatusCode);
        var impossible = new
        {
            exclusions = new[] { "marie", "alex", "sam" }
            .Select(person => new { giverId = Id("owner"), recipientId = Id(person) }).ToArray()
        };
        var rejected = await owner.PostAsJsonAsync(route, impossible);
        Assert.Equal(HttpStatusCode.UnprocessableEntity, rejected.StatusCode);
        using var problem = JsonDocument.Parse(await rejected.Content.ReadAsStringAsync());
        Assert.Equal("draw_impossible", problem.RootElement.GetProperty("code").GetString());
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync($"/v1/events/{id}/draw")).StatusCode);
        var allowed = new
        {
            exclusions = new[]
        {
            new { giverId = Id("owner"), recipientId = Id("marie") },
            new { giverId = Id("marie"), recipientId = Id("owner") },
            new { giverId = Id("alex"), recipientId = Id("sam") },
        }
        };
        _events.RejectFence = true;
        Assert.Equal(HttpStatusCode.Conflict, (await owner.PostAsJsonAsync(route, allowed)).StatusCode);
        _events.RejectFence = false;
        Assert.Equal(HttpStatusCode.NoContent, (await owner.PostAsJsonAsync(route, allowed)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await owner.PostAsJsonAsync(route, allowed)).StatusCode);
        var ownerDraw = await Json(owner, $"/v1/events/{id}/draw");
        var marieDraw = await Json(marie, $"/v1/events/{id}/draw");
        var alexDraw = await Json(alex, $"/v1/events/{id}/draw");
        Assert.Equal(2, ownerDraw.EnumerateObject().Count());
        Assert.NotEqual(Id("marie"), ownerDraw.GetProperty("recipientId").GetString());
        Assert.NotEqual(Id("owner"), marieDraw.GetProperty("recipientId").GetString());
        Assert.NotEqual(Id("sam"), alexDraw.GetProperty("recipientId").GetString());
    }

    [Fact]
    public async Task DatePollRevocationRetainsTotalsAndDoesNotRestoreAccessOnReconnect()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var dates = new[] { "2027-12-06", "2027-12-07" };
        var created = await owner.PostAsJsonAsync("/v1/event-polls", new
        {
            participantIds = new[] { Id("marie") },
            options = dates,
            targetTenThousandths = 0,
            currency = "CAD",
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var body = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = body.RootElement.GetProperty("id").GetString()!;
        var route = $"/v1/event-polls/{id}/votes";
        Assert.Equal(HttpStatusCode.NoContent, (await marie.PutAsJsonAsync(route, new { dates })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await marie.PutAsJsonAsync(route, new { dates = new[] { dates[1] } })).StatusCode);
        var stale = await _polls.FindAsync(id, default);
        Assert.Equal(HttpStatusCode.NoContent, (await marie.PutAsJsonAsync(route, new { dates = new[] { dates[0] } })).StatusCode);
        Assert.False(await _polls.TryReplaceAsync(stale!, stale!.Poll, default));
        var connection = Assert.Single((await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray());
        var version = Uri.EscapeDataString(connection.GetProperty("version").GetString()!);
        Assert.Equal(HttpStatusCode.NoContent, (await owner.DeleteAsync($"/v1/connections/{Id("marie")}?version={version}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.PutAsJsonAsync(route, new { dates })).StatusCode);
        var poll = Assert.Single((await Json(owner, "/v1/event-polls")).GetProperty("items").EnumerateArray());
        Assert.Equal(new[] { 1, 0 }, poll.GetProperty("options").EnumerateArray().Select(o => o.GetProperty("count").GetInt32()));
        await Connect(owner, marie, "marie");
        Assert.Empty((await Json(marie, "/v1/event-polls")).GetProperty("items").EnumerateArray());
        var export = Assert.Single((await Json(marie, "/v1/me/export")).GetProperty("eventPolls").EnumerateArray());
        Assert.Equal(dates[0], Assert.Single(export.GetProperty("myVotes").EnumerateArray()).GetString());
    }

    [Fact]
    public async Task DatePollVotesArePrivateAndFinalizeIntoAnEvent()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var dates = new[] { "2027-12-06", "2027-12-07", "2027-12-13" };
        var created = await owner.PostAsJsonAsync("/v1/event-polls", new
        {
            participantIds = new[] { Id("marie"), Id("alex") },
            options = dates,
            targetTenThousandths = 300000,
            currency = "CAD",
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var json = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = json.RootElement.GetProperty("id").GetString();
        var voteRoute = $"/v1/event-polls/{id}/votes";
        var finalizeRoute = $"/v1/event-polls/{id}/finalize";
        Assert.Empty((await Json(owner, "/v1/events")).GetProperty("items").EnumerateArray());
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.PutAsJsonAsync(voteRoute, new { dates })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PutAsJsonAsync(voteRoute, new { dates = new[] { dates[0], dates[0] } })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PutAsJsonAsync(voteRoute, new { dates = new[] { "2027-12-08" } })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PutAsJsonAsync(voteRoute, new { dates = new[] { "2027-12-07T00:00:00Z" } })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await marie.PutAsJsonAsync(voteRoute, new { dates = dates[..2] })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await alex.PutAsJsonAsync(voteRoute, new { dates = new[] { dates[1] } })).StatusCode);
        var poll = Assert.Single((await Json(marie, "/v1/event-polls")).GetProperty("items").EnumerateArray());
        Assert.Equal(new[] { 1, 2, 0 }, poll.GetProperty("options").EnumerateArray().Select(o => o.GetProperty("count").GetInt32()));
        Assert.Equal(dates[..2], poll.GetProperty("myVotes").EnumerateArray().Select(v => v.GetString()));
        Assert.False(poll.TryGetProperty("votes", out _));
        var exported = Assert.Single((await Json(marie, "/v1/me/export")).GetProperty("eventPolls").EnumerateArray());
        Assert.Equal(dates[..2], exported.GetProperty("myVotes").EnumerateArray().Select(v => v.GetString()));
        Assert.Equal(dates, exported.GetProperty("options").EnumerateArray().Select(v => v.GetString()));
        Assert.Equal(new[] { Id("marie") }, exported.GetProperty("participantIds").EnumerateArray().Select(v => v.GetString()));
        Assert.False(exported.TryGetProperty("votes", out _));
        var ownerExport = Assert.Single((await Json(owner, "/v1/me/export")).GetProperty("eventPolls").EnumerateArray());
        Assert.Equal(3, ownerExport.GetProperty("participantIds").GetArrayLength());
        Assert.Equal(HttpStatusCode.NotFound, (await marie.PostAsJsonAsync(finalizeRoute, new { date = dates[1] })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.PostAsJsonAsync(finalizeRoute, new { date = "2027-12-08" })).StatusCode);
        _polls.RejectWrites = true;
        Assert.Equal(HttpStatusCode.Conflict, (await owner.PostAsJsonAsync(finalizeRoute, new { date = dates[1] })).StatusCode);
        _polls.RejectWrites = false;
        Assert.Equal(HttpStatusCode.NoContent, (await owner.PostAsJsonAsync(finalizeRoute, new { date = dates[1] })).StatusCode);
        Assert.Empty((await Json(marie, "/v1/event-polls")).GetProperty("items").EnumerateArray());
        var finalized = Assert.Single((await Json(marie, "/v1/events")).GetProperty("items").EnumerateArray());
        Assert.Equal(dates[1], finalized.GetProperty("date").GetString());
        var exportedEvent = Assert.Single((await Json(marie, "/v1/me/export")).GetProperty("events").EnumerateArray());
        Assert.Equal(dates[..2], exportedEvent.GetProperty("myPollVotes").EnumerateArray().Select(v => v.GetString()));
        Assert.Equal(dates, exportedEvent.GetProperty("pollOptions").EnumerateArray().Select(v => v.GetString()));
    }

    [Fact]
    public async Task ExchangeDrawIsAtomicAndRevealsOnlyTheCallersRecipient()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var sam = Client("sam");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        await Connect(owner, sam, "sam");
        var created = await owner.PostAsJsonAsync("/v1/events", new
        {
            kind = "exchange",
            beneficiaryId = (string?)null,
            participantIds = new[] { Id("marie"), Id("alex"), Id("sam") },
            date = "2027-03-15",
            targetTenThousandths = 300000,
            currency = "CAD",
            yearly = true,
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var json = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = json.RootElement.GetProperty("id").GetString();
        var route = $"/v1/events/{id}/draw";
        Assert.Equal(HttpStatusCode.NotFound, (await marie.PostAsync(route, null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.GetAsync(route)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync(route)).StatusCode);
        _events.RejectFence = true;
        Assert.Equal(HttpStatusCode.Conflict, (await owner.PostAsync(route, null)).StatusCode);
        _events.RejectFence = false;
        Assert.Equal(HttpStatusCode.NoContent, (await owner.PostAsync(route, null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await owner.PostAsync(route, null)).StatusCode);
        var participants = new[] { "owner", "marie", "alex", "sam" };
        var clients = new[] { owner, marie, alex, sam };
        var recipients = new List<string>();
        for (var i = 0; i < clients.Length; i++)
        {
            var result = await Json(clients[i], route);
            Assert.Equal(2, result.EnumerateObject().Count());
            var recipient = result.GetProperty("recipientId").GetString()!;
            Assert.NotEqual(Id(participants[i]), recipient);
            recipients.Add(recipient);
            var eventResponse = await Json(clients[i], $"/v1/events/{id}");
            Assert.False(eventResponse.TryGetProperty("draws", out _));
            var exportedEvent = Assert.Single((await Json(clients[i], "/v1/me/export"))
                .GetProperty("events").EnumerateArray());
            var exportedDraw = Assert.Single(exportedEvent.GetProperty("drawAssignments").EnumerateArray());
            Assert.Equal(2, exportedDraw.EnumerateObject().Count());
            Assert.Equal(recipient, exportedDraw.GetProperty("recipientId").GetString());
            Assert.Equal("2027-03-15", exportedDraw.GetProperty("occurrence").GetString());
        }
        Assert.Equal(participants.Select(Id).Order(), recipients.Order());
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.GetAsync(route)).StatusCode);
        _clock.Advance(new DateTimeOffset(2027, 3, 16, 0, 0, 0, TimeSpan.Zero) - _clock.Now);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync(route)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await owner.PostAsync(route, null)).StatusCode);
        var history = Assert.Single((await Json(owner, "/v1/me/export")).GetProperty("events").EnumerateArray())
            .GetProperty("drawAssignments").EnumerateArray().ToArray();
        Assert.Equal(new[] { "2027-03-15", "2028-03-15" },
            history.Select(draw => draw.GetProperty("occurrence").GetString()));
        var currentRecipients = new List<string>();
        foreach (var client in clients)
            currentRecipients.Add((await Json(client, route)).GetProperty("recipientId").GetString()!);
        var giverIndex = currentRecipients.FindIndex(recipient => recipient != Id("owner"));
        var recipientId = currentRecipients[giverIndex];
        var connection = (await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray()
            .Single(item => item.GetProperty("id").GetString() == recipientId);
        var version = Uri.EscapeDataString(connection.GetProperty("version").GetString()!);
        Assert.Equal(HttpStatusCode.NoContent, (await owner.DeleteAsync($"/v1/connections/{recipientId}?version={version}")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await clients[giverIndex].GetAsync(route)).StatusCode);
        var exportedAfterDisconnect = Assert.Single((await Json(clients[giverIndex], "/v1/me/export"))
            .GetProperty("events").EnumerateArray()).GetProperty("drawAssignments").EnumerateArray();
        Assert.DoesNotContain(exportedAfterDisconnect,
            draw => draw.GetProperty("recipientId").GetString() == recipientId);
    }

    [Fact]
    public async Task EventCreationCapturesCurrencyAndIsVisibleOnlyToConnectedParticipants()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var stored = await _users.FindAsync(Id("owner"), default);
        _users.Seed(stored!.User with { DefaultCurrency = "CAD" });

        var created = await owner.PostAsJsonAsync("/v1/events", new
        {
            kind = "birthday",
            beneficiaryId = Id("marie"),
            participantIds = new[] { Id("marie"), Id("alex") },
            date = "2027-03-15",
            targetTenThousandths = 300000,
            currency = (string?)null,
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var json = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = json.RootElement.GetProperty("id").GetString();
        Assert.Equal("CAD", json.RootElement.GetProperty("currency").GetString());
        Assert.False(json.RootElement.GetProperty("yearly").GetBoolean());
        Assert.Equal("2027-03-15", json.RootElement.GetProperty("nextOccurrence").GetString());
        Assert.Equal("marie", json.RootElement.GetProperty("beneficiaryDisplayName").GetString());
        Assert.Equal(300000, json.RootElement.GetProperty("targetTenThousandths").GetInt64());
        Assert.Equal(3, json.RootElement.GetProperty("participantIds").GetArrayLength());
        Assert.Equal(HttpStatusCode.OK, (await marie.GetAsync($"/v1/events/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await alex.GetAsync($"/v1/events/{id}")).StatusCode);
        Assert.DoesNotContain((await Json(alex, "/v1/connections")).GetProperty("items").EnumerateArray(),
            connection => connection.GetProperty("id").GetString() == Id("marie"));
        Assert.Equal("marie", (await Json(alex, $"/v1/events/{id}")).GetProperty("beneficiaryDisplayName").GetString());
        await Profile("marie", "Marie updated");
        Assert.Equal("Marie updated", Assert.Single((await Json(alex, "/v1/events")).GetProperty("items").EnumerateArray())
            .GetProperty("beneficiaryDisplayName").GetString());
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.GetAsync($"/v1/events/{id}")).StatusCode);
        Assert.Single((await Json(marie, "/v1/events")).GetProperty("items").EnumerateArray());
        Assert.Empty((await Json(outsider, "/v1/events")).GetProperty("items").EnumerateArray());
        var export = await Json(marie, "/v1/me/export");
        var exportedEvent = Assert.Single(export.GetProperty("events").EnumerateArray());
        Assert.Equal(Id("marie"), Assert.Single(exportedEvent.GetProperty("participantIds").EnumerateArray()).GetString());
        Assert.Equal(3, Assert.Single((await Json(owner, "/v1/me/export")).GetProperty("events").EnumerateArray())
            .GetProperty("participantIds").GetArrayLength());
        await Profile("marie", "Marie updated", "deleting");
        Assert.Equal(JsonValueKind.Null, (await Json(alex, $"/v1/events/{id}")).GetProperty("beneficiaryDisplayName").ValueKind);
    }

    [Fact]
    public async Task YearlyEventAdvancesForAllParticipantsAndExportsItsOriginalDate()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var created = await owner.PostAsJsonAsync("/v1/events", new
        {
            kind = "birthday",
            beneficiaryId = Id("marie"),
            participantIds = new[] { Id("marie") },
            date = "2027-03-15",
            targetTenThousandths = 300000,
            currency = "CAD",
            yearly = true,
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var json = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = json.RootElement.GetProperty("id").GetString();
        _clock.Advance(new DateTimeOffset(2027, 3, 16, 0, 0, 0, TimeSpan.Zero) - _clock.Now);

        var occurrence = await Json(marie, $"/v1/events/{id}");
        Assert.True(occurrence.GetProperty("yearly").GetBoolean());
        Assert.Equal("2027-03-15", occurrence.GetProperty("date").GetString());
        Assert.Equal("2028-03-15", occurrence.GetProperty("nextOccurrence").GetString());
        Assert.Equal("CAD", occurrence.GetProperty("currency").GetString());
        Assert.Equal(300000, occurrence.GetProperty("targetTenThousandths").GetInt64());
        Assert.Equal(2, occurrence.GetProperty("participantIds").GetArrayLength());
        Assert.Equal("2028-03-15", Assert.Single((await Json(owner, "/v1/events"))
            .GetProperty("items").EnumerateArray()).GetProperty("nextOccurrence").GetString());
        var exported = Assert.Single((await Json(owner, "/v1/me/export")).GetProperty("events").EnumerateArray());
        Assert.True(exported.GetProperty("yearly").GetBoolean());
        Assert.Equal("2027-03-15", exported.GetProperty("date").GetString());
    }

    [Fact]
    public async Task EventRejectsInvalidInputAndDisconnectDoesNotRestoreAccessOnReconnect()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var invalid = await owner.PostAsJsonAsync("/v1/events", new
        {
            kind = "birthday",
            beneficiaryId = Id("marie"),
            participantIds = new[] { Id("outsider") },
            date = "2027-03-15",
            targetTenThousandths = 300000,
            currency = "CAD",
        });
        Assert.Equal(HttpStatusCode.NotFound, invalid.StatusCode);
        var created = await owner.PostAsJsonAsync("/v1/events", new
        {
            kind = "birthday",
            beneficiaryId = Id("marie"),
            participantIds = new[] { Id("marie") },
            date = "2027-03-15",
            targetTenThousandths = 300000,
            currency = "EUR",
        });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        using var document = JsonDocument.Parse(await created.Content.ReadAsStringAsync());
        var id = document.RootElement.GetProperty("id").GetString();
        Assert.Equal("EUR", document.RootElement.GetProperty("currency").GetString());
        var connection = Assert.Single((await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray());
        var version = Uri.EscapeDataString(connection.GetProperty("version").GetString()!);
        Assert.Equal(HttpStatusCode.NoContent, (await owner.DeleteAsync($"/v1/connections/{Id("marie")}?version={version}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/events/{id}")).StatusCode);
        Assert.Equal(JsonValueKind.Null, (await Json(owner, $"/v1/events/{id}")).GetProperty("beneficiaryDisplayName").ValueKind);
        await Connect(owner, marie, "marie");
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/events/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await owner.GetAsync($"/v1/events/{id}")).StatusCode);
        Assert.Equal(JsonValueKind.Null, (await Json(owner, $"/v1/events/{id}")).GetProperty("beneficiaryDisplayName").ValueKind);
        _events.RejectFence = true;
        Assert.Equal(HttpStatusCode.Conflict, (await owner.GetAsync($"/v1/events/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await owner.GetAsync("/v1/me/export")).StatusCode);
    }

    [Fact]
    public async Task ReserverRecordsParticipantsInWishCurrencyAndExportRespectsTheirPrivacy()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var sam = Client("sam");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        await Connect(marie, alex, "alex", "marie");
        await Connect(marie, sam, "sam", "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var wish = _wishes.Items[list.Id][0] with { Amount = new WishAmount(500_000, "CAD") };
        _wishes.Items[list.Id] = [wish];
        var reservationPath = $"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation";
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsync(reservationPath, null)).StatusCode);
        var token = _reservations.Items["res:" + wish.Id].Token;
        var path = $"/v1/lists/{list.Id}/wishes/{wish.Id}/shared-purchase";
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PostAsJsonAsync($"{path}?token={token}", new { currency = "EUR" })).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync($"{path}?token={token}", new { currency = (string?)null })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await marie.PostAsJsonAsync($"{path}?token={token}", new { currency = "CAD" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync($"{path}?token={token}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.GetAsync($"{path}?token={token}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"{path}?token=wrong")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.PutAsJsonAsync(
            $"{path}/participants/{Id("outsider")}?token={token}", new { amountTenThousandths = 1 })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PutAsJsonAsync(
            $"{path}/participants/{Id("alex")}?token={token}", new { amountTenThousandths = -1 })).StatusCode);
        foreach (var (uid, amount) in new[] { ("alex", 200_000L), ("sam", 100_000L), ("marie", 200_000L) })
            Assert.Equal(HttpStatusCode.OK, (await marie.PutAsJsonAsync(
                $"{path}/participants/{Id(uid)}?token={token}", new { amountTenThousandths = amount })).StatusCode);

        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/events", new
        {
            kind = "birthday",
            beneficiaryId = Id("alex"),
            participantIds = new[] { Id("alex") },
            date = "2027-03-15",
            targetTenThousandths = 300000,
            currency = "CAD",
        })).StatusCode);
        var purchase = await Json(marie, $"{path}?token={token}");
        Assert.Equal("CAD", purchase.GetProperty("currency").GetString());
        Assert.Equal(3, purchase.GetProperty("participants").GetArrayLength());
        var alexExport = await Json(alex, "/v1/me/export");
        var exported = Assert.Single(alexExport.GetProperty("sharedPurchases").EnumerateArray());
        Assert.Equal(Id("alex"), Assert.Single(exported.GetProperty("participants").EnumerateArray()).GetProperty("userId").GetString());
        var alexEvent = Assert.Single(alexExport.GetProperty("events").EnumerateArray());
        Assert.Equal(Id("alex"), Assert.Single(alexEvent.GetProperty("participantIds").EnumerateArray()).GetString());
        Assert.DoesNotContain(Id("sam"), alexExport.GetRawText());
        Assert.DoesNotContain(token, alexExport.GetRawText());
        var marieExport = await Json(marie, "/v1/me/export");
        Assert.Equal(3, Assert.Single(marieExport.GetProperty("sharedPurchases").EnumerateArray()).GetProperty("participants").GetArrayLength());
        Assert.Equal(2, Assert.Single(marieExport.GetProperty("events").EnumerateArray()).GetProperty("participantIds").GetArrayLength());
        Assert.Empty((await Json(owner, "/v1/me/export")).GetProperty("sharedPurchases").EnumerateArray());
        Assert.Equal(HttpStatusCode.OK, (await marie.DeleteAsync($"{path}/participants/{Id("alex")}?token={token}")).StatusCode);
        Assert.Empty((await Json(alex, "/v1/me/export")).GetProperty("sharedPurchases").EnumerateArray());
    }

    [Fact]
    public async Task PurchaseInvitationsAreScopedRevocableAndDoNotRevealTheGiftOrOtherParticipants()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var sam = Client("sam");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        await Connect(marie, alex, "alex", "marie");
        await Connect(marie, sam, "sam", "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var wish = _wishes.Items[list.Id][0];
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsync($"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation", null)).StatusCode);
        var token = _reservations.Items["res:" + wish.Id].Token;
        var path = $"/v1/lists/{list.Id}/wishes/{wish.Id}/shared-purchase";
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsJsonAsync($"{path}?token={token}", new { currency = "CAD" })).StatusCode);
        foreach (var uid in new[] { "alex", "sam" })
            Assert.Equal(HttpStatusCode.OK, (await marie.PutAsJsonAsync(
                $"{path}/participants/{Id(uid)}?token={token}", new { amountTenThousandths = 200_000 })).StatusCode);
        var inbox = await Json(alex, "/v1/me/shared-purchase-invitations");
        var item = Assert.Single(inbox.GetProperty("items").EnumerateArray());
        Assert.Equal("marie", item.GetProperty("inviterDisplayName").GetString());
        Assert.Equal(200_000, item.GetProperty("amountTenThousandths").GetInt64());
        Assert.Equal("CAD", item.GetProperty("currency").GetString());
        Assert.DoesNotContain(wish.Name, inbox.GetRawText());
        Assert.DoesNotContain(Id("sam"), inbox.GetRawText());
        Assert.DoesNotContain(token, inbox.GetRawText());
        Assert.Empty((await Json(owner, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        Assert.Empty((await Json(outsider, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        var purchaseId = _reservations.Items["res:" + wish.Id].PurchaseId!;
        var stored = (await _purchases.FindAsync(list.Id, purchaseId, default))!.Purchase;
        _purchases.Seed(stored with { Settled = true });
        Assert.Empty((await Json(alex, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        _purchases.Seed(stored with { Participants = stored.Participants.Select(p => p with { ConnectionVersion = null }).ToArray() });
        Assert.Empty((await Json(alex, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        _purchases.Seed(stored);
        _purchases.RejectFence = true;
        Assert.Equal(HttpStatusCode.Conflict, (await alex.GetAsync("/v1/me/shared-purchase-invitations")).StatusCode);
        _purchases.RejectFence = false;
        var connection = Assert.Single((await Json(alex, "/v1/connections")).GetProperty("items").EnumerateArray());
        var version = Uri.EscapeDataString(connection.GetProperty("version").GetString()!);
        Assert.Equal(HttpStatusCode.NoContent,
            (await alex.DeleteAsync($"/v1/connections/{Id("marie")}?version={version}")).StatusCode);
        Assert.Empty((await Json(alex, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        await Connect(marie, alex, "alex", "marie");
        Assert.Empty((await Json(alex, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        Assert.Equal(HttpStatusCode.OK,
            (await marie.PutAsJsonAsync($"{path}/participants/{Id("alex")}?token={token}", new { amountTenThousandths = 100_000 })).StatusCode);
        Assert.Empty((await Json(alex, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        Assert.Equal(HttpStatusCode.OK, (await marie.DeleteAsync($"{path}/participants/{Id("alex")}?token={token}")).StatusCode);
        Assert.Equal(HttpStatusCode.OK,
            (await marie.PutAsJsonAsync($"{path}/participants/{Id("alex")}?token={token}", new { amountTenThousandths = 100_000 })).StatusCode);
        Assert.Equal(100_000, Assert.Single((await Json(alex, "/v1/me/shared-purchase-invitations"))
            .GetProperty("items").EnumerateArray()).GetProperty("amountTenThousandths").GetInt64());
        Assert.Equal(HttpStatusCode.OK, (await marie.DeleteAsync($"{path}/participants/{Id("alex")}?token={token}")).StatusCode);
        Assert.Empty((await Json(alex, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
        Assert.Equal(HttpStatusCode.OK,
            (await marie.PutAsJsonAsync($"{path}/participants/{Id("alex")}?token={token}", new { amountTenThousandths = 100_000 })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent,
            (await marie.DeleteAsync($"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation?token={token}")).StatusCode);
        Assert.Empty((await Json(alex, "/v1/me/shared-purchase-invitations")).GetProperty("items").EnumerateArray());
    }

    [Fact]
    public async Task PurchaseCapturesPreferenceWithoutFollowingLaterChanges()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var wish = _wishes.Items[list.Id][0];
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsync($"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation", null)).StatusCode);
        var token = _reservations.Items["res:" + wish.Id].Token;
        var path = $"/v1/lists/{list.Id}/wishes/{wish.Id}/shared-purchase?token={token}";
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PostAsJsonAsync(path, new { currency = (string?)null })).StatusCode);
        var profile = (await _users.FindAsync(Id("marie"), default))!;
        _users.Seed(profile.User with { DefaultCurrency = "CAD" });
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync(path, new { currency = (string?)null })).StatusCode);
        _users.Seed(profile.User with { DefaultCurrency = "EUR" });
        Assert.Equal("CAD", (await Json(marie, path)).GetProperty("currency").GetString());
    }

    [Fact]
    public async Task RevokedListAccessCannotCreatePurchaseOrRevealWishCurrency()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, list, "marie", true, ETag(list))).StatusCode);
        var wish = _wishes.Items[list.Id][0] with { Amount = new WishAmount(500_000, "CAD") };
        _wishes.Items[list.Id] = [wish];
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsync($"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation", null)).StatusCode);
        var token = _reservations.Items["res:" + wish.Id].Token;
        var current = _lists.Document(list.Id);
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, current, "marie", false, ETag(current))).StatusCode);

        var result = await marie.PostAsJsonAsync(
            $"/v1/lists/{list.Id}/wishes/{wish.Id}/shared-purchase?token={token}", new { currency = (string?)null });

        Assert.Equal(HttpStatusCode.NotFound, result.StatusCode);
        Assert.DoesNotContain("CAD", await result.Content.ReadAsStringAsync());
        Assert.Null(_reservations.Items["res:" + wish.Id].PurchaseId);
    }

    [Fact]
    public async Task RevocationBetweenAccessCheckAndPurchaseCreationRequiresRetry()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var wish = _wishes.Items[list.Id][0];
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsync($"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation", null)).StatusCode);
        var token = _reservations.Items["res:" + wish.Id].Token;
        var reads = 0;
        _lists.BeforeFind = () =>
        {
            if (++reads == 2) _lists.Seed(_lists.Document(list.Id) with { Grants = [] });
        };
        var result = await marie.PostAsJsonAsync(
            $"/v1/lists/{list.Id}/wishes/{wish.Id}/shared-purchase?token={token}", new { currency = "CAD" });

        Assert.Equal(HttpStatusCode.Conflict, result.StatusCode);
        Assert.Null(_reservations.Items["res:" + wish.Id].PurchaseId);
    }

    [Fact]
    public async Task SettlementAndConcurrentChangesPreventParticipantEdits()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var wish = _wishes.Items[list.Id][0];
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsync($"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation", null)).StatusCode);
        var token = _reservations.Items["res:" + wish.Id].Token;
        var path = $"/v1/lists/{list.Id}/wishes/{wish.Id}/shared-purchase";
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsJsonAsync($"{path}?token={token}", new { currency = "CAD" })).StatusCode);
        var participantPath = $"{path}/participants/{Id("marie")}?token={token}";
        Assert.Equal(HttpStatusCode.OK,
            (await marie.PutAsJsonAsync(participantPath, new { amountTenThousandths = 200_000 })).StatusCode);
        _purchases.RejectWrites = true;
        Assert.Equal(HttpStatusCode.Conflict, (await marie.DeleteAsync(participantPath)).StatusCode);
        _purchases.RejectWrites = false;
        var purchaseId = _reservations.Items["res:" + wish.Id].PurchaseId!;
        var stored = (await _purchases.FindAsync(list.Id, purchaseId, default))!;
        _purchases.Seed(stored.Purchase with { Settled = true });
        Assert.Equal(HttpStatusCode.Conflict, (await marie.DeleteAsync(participantPath)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict,
            (await marie.PutAsJsonAsync(participantPath, new { amountTenThousandths = 100_000 })).StatusCode);
        _purchases.RejectFence = true;
        Assert.Equal(HttpStatusCode.Conflict, (await marie.GetAsync($"{path}?token={token}")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await marie.GetAsync("/v1/me/export")).StatusCode);
    }

    [Fact]
    public async Task Export_ReturnsOnlyMyDataWithoutOtherPeoplesHiddenReservationsOrTokens()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        var owned = List("My list");
        var someoneElses = List("Private list", owner: "marie");
        var ownWish = _wishes.Items[owned.Id][0];
        var otherWish = _wishes.Items[someoneElses.Id][0];
        _reservations.Items["res:" + ownWish.Id] =
            new("res:" + ownWish.Id, owned.Id, "reservation", ownWish.Id, Id("marie"), "hidden", _clock.Now, "hidden-secret");
        _reservations.Items["res:" + otherWish.Id] =
            new("res:" + otherWish.Id, someoneElses.Id, "reservation", otherWish.Id, Id("owner"), "hidden", _clock.Now, "owner-secret");
        _reports.Items.Add(new("own-report", "report", Id("owner"), "user", Id("marie"), "abuse", "new", _clock.Now));
        _reports.Items.Add(new("other-report", "report", Id("outsider"), "user", Id("owner"), "private-reason", "new", _clock.Now));
        Assert.Equal(HttpStatusCode.Created, (await owner.PostAsJsonAsync("/v1/invitations", new { email = "pending@example.com" })).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await outsider.PostAsJsonAsync("/v1/invitations", new { email = "owner@example.com" })).StatusCode);

        var response = await owner.GetAsync("/v1/me/export");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.True(response.Headers.CacheControl?.NoStore);
        Assert.Equal("attachment", response.Content.Headers.ContentDisposition?.DispositionType);
        var text = await response.Content.ReadAsStringAsync();
        using var json = JsonDocument.Parse(text);
        var root = json.RootElement;
        Assert.Equal(1, root.GetProperty("formatVersion").GetInt32());
        Assert.Equal(Id("owner"), root.GetProperty("profile").GetProperty("id").GetString());
        var list = Assert.Single(root.GetProperty("lists").EnumerateArray());
        Assert.Equal("My list", list.GetProperty("name").GetString());
        Assert.Equal(ownWish.Name, Assert.Single(list.GetProperty("wishes").EnumerateArray()).GetProperty("name").GetString());
        Assert.Equal(Id("marie"), Assert.Single(root.GetProperty("connections").EnumerateArray()).GetProperty("id").GetString());
        Assert.Equal(2, root.GetProperty("invitations").GetArrayLength());
        Assert.Equal(otherWish.Id, Assert.Single(root.GetProperty("reservations").EnumerateArray()).GetProperty("wishId").GetString());
        Assert.Equal("own-report", Assert.Single(root.GetProperty("reports").EnumerateArray()).GetProperty("id").GetString());
        Assert.DoesNotContain("Private list", text);
        Assert.DoesNotContain("hidden-secret", text);
        Assert.DoesNotContain("owner-secret", text);
        Assert.DoesNotContain("other-report", text);
        Assert.DoesNotContain("private-reason", text);
        Assert.DoesNotContain("authUid", text);
        Assert.Equal(HttpStatusCode.OK, (await owner.GetAsync("/v1/me")).StatusCode);
    }

    [Fact]
    public async Task Export_RequiresAnActiveAccount_AndNeverUsesAnUnverifiedEmailForIncomingInvitations()
    {
        using var sender = Client("sender");
        using var unverified = Client("owner", false);
        Assert.Equal(HttpStatusCode.Created, (await sender.PostAsJsonAsync("/v1/invitations", new { email = "owner@example.com" })).StatusCode);
        Assert.Empty((await Json(unverified, "/v1/me/export")).GetProperty("invitations").EnumerateArray());
        Assert.Equal(HttpStatusCode.Unauthorized, (await _factory.CreateClient().GetAsync("/v1/me/export")).StatusCode);
        await Profile("owner", null, "deleting");
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.GetAsync("/v1/me/export")).StatusCode);
    }

    [Fact]
    public async Task Export_ListChangedDuringRead_RequiresRetry()
    {
        using var owner = Client("owner");
        var list = List();
        _wishes.BeforeRead = () => _lists.Seed(list with { Name = "Changed" });
        Assert.Equal(HttpStatusCode.Conflict, (await owner.GetAsync("/v1/me/export")).StatusCode);
    }

    [Fact]
    public async Task RemovingConnectionRevokesBothDirectionsWithoutRestoringOldGrantsOnReconnect()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var first = List();
        var second = List(owner: "marie");
        await Change(owner, first, "marie", true, ETag(first));
        await Change(marie, second, "owner", true, ETag(second));
        var wish = _wishes.Items[first.Id][0];
        var reservePath = $"/v1/lists/{first.Id}/wishes/{wish.Id}/reservation";
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsync(reservePath, null)).StatusCode);
        var connection = Assert.Single((await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray());
        var version = connection.GetProperty("version").GetString();
        var removal = $"/v1/connections/{Id("marie")}?version={version}";
        Assert.Equal(HttpStatusCode.NoContent, (await owner.DeleteAsync(removal)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{first.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync($"/v1/lists/{second.Id}")).StatusCode);
        Assert.Single(_reservations.Items);
        var reservationToken = Assert.Single(_reservations.Items.Values).Token;
        Assert.Equal(HttpStatusCode.NoContent, (await marie.PutAsync($"{reservePath}/visibility?token={reservationToken}&visibility=anonymous", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await marie.DeleteAsync($"{reservePath}?token={reservationToken}")).StatusCode);
        await Connect(owner, marie, "marie");
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{first.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync($"/v1/lists/{second.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.DeleteAsync(removal)).StatusCode);
        var refreshed = _lists.Document(first.Id);
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, refreshed, "marie", true, ETag(refreshed))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await marie.GetAsync($"/v1/lists/{first.Id}")).StatusCode);
    }

    [Fact]
    public async Task RemovingConnectionsRequiresTheBoundParticipantAndCurrentVersion()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var outsider = Client("outsider");
        using var unverified = Client("owner", false);
        await Connect(owner, marie, "marie");
        var connection = Assert.Single((await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray());
        var version = connection.GetProperty("version").GetString();
        var path = $"/v1/connections/{Id("marie")}?version={version}";
        Assert.Equal(HttpStatusCode.Unauthorized, (await _factory.CreateClient().DeleteAsync(path)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.DeleteAsync(path)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.DeleteAsync(path)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.DeleteAsync($"{path}wrong")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await owner.DeleteAsync($"/v1/connections/{Id("marie")}")).StatusCode);
        Assert.Single((await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray());
    }

    [Fact]
    public async Task ShareRacingReconnectionCannotReviveAnOldGrant()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        _lists.BeforeReplace = () =>
        {
            var relationship = Assert.Single(_relationships.Documents);
            var stored = _relationships.FindAsync(relationship.Id, default).GetAwaiter().GetResult()!;
            Assert.True(_relationships.TryReplaceAsync(
                stored.Relationship with { ConnectionVersion = Guid.NewGuid().ToString("N") },
                stored.ETag, default).GetAwaiter().GetResult());
        };
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, list, "marie", true, ETag(list))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        var settings = await Json(owner, $"/v1/lists/{list.Id}/sharing");
        Assert.False(Assert.Single(settings.GetProperty("items").EnumerateArray()).GetProperty("shared").GetBoolean());
    }

    [Fact]
    public async Task ExistingLegacyGrantsContinueToWorkUntilConnectionChanges()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var current = Assert.Single(_relationships.Documents);
        var stored = (await _relationships.FindAsync(current.Id, default))!;
        Assert.True(await _relationships.TryReplaceAsync(current with { ConnectionVersion = null }, stored.ETag, default));
        var list = List();
        _lists.Seed(list with { Grants = [Id("marie")] });
        Assert.Equal(HttpStatusCode.OK, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        var connection = Assert.Single((await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray());
        Assert.Equal("legacy", connection.GetProperty("version").GetString());
    }

    [Fact]
    public async Task ReportsRecordOnlyVisibleTargetsAndAcknowledgeAfterWrite()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        async Task<HttpResponseMessage> Report(HttpClient client, string kind, string target, string reason = "  concerning content  ") =>
            await client.PostAsJsonAsync("/v1/reports", new { targetKind = kind, targetId = target, reason });

        Assert.Equal(HttpStatusCode.Created, (await Report(marie, "list", list.Id)).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await Report(marie, "listOwner", list.Id)).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await Report(owner, "connection", Id("marie"))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Report(outsider, "list", list.Id)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Report(owner, "list", list.Id)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Report(owner, "listOwner", list.Id)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Report(outsider, "connection", Id("marie"))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Report(marie, "list", list.Id, "   ")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Report(marie, "list", list.Id, new string('x', 501))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Report(marie, "unknown", list.Id)).StatusCode);
        Assert.Equal(3, _reports.Items.Count);
        Assert.Equal(("list", list.Id), (_reports.Items[0].SubjectType, _reports.Items[0].SubjectId));
        Assert.Equal(("user", Id("owner")), (_reports.Items[1].SubjectType, _reports.Items[1].SubjectId));
        Assert.Equal(("user", Id("marie")), (_reports.Items[2].SubjectType, _reports.Items[2].SubjectId));
        Assert.All(_reports.Items, r =>
        {
            Assert.Equal("pending", r.Status);
            Assert.Equal("concerning content", r.Reason);
        });
        await Change(owner, list, "marie", false, ETag(_lists.Document(list.Id)));
        Assert.Equal(HttpStatusCode.NotFound, (await Report(marie, "listOwner", list.Id)).StatusCode);
        Assert.Equal(3, _reports.Items.Count);
    }

    [Fact]
    public async Task ReportsCanIdentifyOnlyMyCurrentInboundInviter()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var outsider = Client("outsider");
        Assert.Equal(HttpStatusCode.Created, (await owner.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" })).StatusCode);
        var invitation = Assert.Single((await Json(marie, "/v1/invitations")).GetProperty("items").EnumerateArray());
        var id = invitation.GetProperty("invitationId").GetString();
        var body = new { targetKind = "inviter", targetId = id, reason = "Unwanted contact" };
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.PostAsJsonAsync("/v1/reports", body)).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsJsonAsync("/v1/reports", body)).StatusCode);
        Assert.Equal(Id("owner"), Assert.Single(_reports.Items).SubjectId);
    }

    [Fact]
    public async Task ReportWriteFailureDoesNotReturnConfirmation()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        _reports.Fail = true;
        var response = await marie.PostAsJsonAsync("/v1/reports",
            new { targetKind = "list", targetId = list.Id, reason = "Concerning" });
        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.Empty(_reports.Items);
    }

    [Fact]
    public async Task OwnerSeesOnlyReservationVisibilityChosenByReserver()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var outsider = Client("outsider");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var original = _wishes.Items[list.Id][0];
        var anonymous = original with { Id = Guid.NewGuid().ToString("D") };
        var full = original with { Id = Guid.NewGuid().ToString("D") };
        _wishes.Items[list.Id] = [original, anonymous, full];
        foreach (var (wish, visibility) in new[] { (original, "nothing"), (anonymous, "anonymous"), (full, "full") })
        {
            var path = $"/v1/lists/{list.Id}/wishes/{wish.Id}/reservation?visibility={visibility}";
            Assert.Equal(HttpStatusCode.Created, (await marie.PostAsync(path, null)).StatusCode);
        }
        var pathOwner = $"/v1/lists/{list.Id}/owner-reservations";
        var items = (await Json(owner, pathOwner)).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal(2, items.Count);
        Assert.DoesNotContain(items, item => item.GetProperty("wishId").GetString() == original.Id);
        Assert.Equal(JsonValueKind.Null, items.Single(item => item.GetProperty("wishId").GetString() == anonymous.Id).GetProperty("displayName").ValueKind);
        Assert.Equal("marie", items.Single(item => item.GetProperty("wishId").GetString() == full.Id).GetProperty("displayName").GetString());
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.GetAsync(pathOwner)).StatusCode);

        var token = _reservations.Items["res:" + full.Id].Token;
        var update = $"/v1/lists/{list.Id}/wishes/{full.Id}/reservation/visibility?token={token}&visibility=nothing";
        Assert.Equal(HttpStatusCode.NotFound, (await owner.PutAsync(update, null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.PutAsync(update, null)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await marie.PutAsync(update.Replace("visibility=nothing", "visibility=invalid"), null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.PutAsync(update.Replace(token, Guid.NewGuid().ToString("D")), null)).StatusCode);
        await Change(owner, list, "marie", false, ETag(_lists.Document(list.Id)));
        Assert.Equal(HttpStatusCode.NoContent, (await marie.PutAsync(update, null)).StatusCode);
        items = (await Json(owner, pathOwner)).GetProperty("items").EnumerateArray().ToList();
        Assert.Single(items);
        Assert.Equal(anonymous.Id, items[0].GetProperty("wishId").GetString());
    }

    [Fact]
    public async Task ReserverCanCancelAfterRevocationWithoutDisclosingListContent()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        await Change(owner, list, "alex", true, ETag(_lists.Document(list.Id)));
        var wishId = _wishes.Items[list.Id][0].Id;
        var path = $"/v1/lists/{list.Id}/wishes/{wishId}/reservation";
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsync(path, null)).StatusCode);
        var oldToken = Assert.Single(_reservations.Items.Values).Token;
        var cancelPath = $"{path}?token={oldToken}";
        Assert.Equal(HttpStatusCode.NotFound, (await owner.DeleteAsync(cancelPath)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await alex.DeleteAsync(cancelPath)).StatusCode);
        await Change(owner, list, "marie", false, ETag(_lists.Document(list.Id)));
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        using var unverifiedMarie = Client("marie", verified: false);
        var mine = await Json(unverifiedMarie, "/v1/my-reservations");
        var item = Assert.Single(mine.GetProperty("items").EnumerateArray());
        Assert.Equal(wishId, item.GetProperty("wishId").GetString());
        Assert.DoesNotContain("Livre", mine.GetRawText());
        Assert.DoesNotContain("Anniversaire", mine.GetRawText());
        Assert.Empty((await Json(alex, "/v1/my-reservations")).GetProperty("items").EnumerateArray());
        Assert.Equal(HttpStatusCode.NoContent, (await unverifiedMarie.DeleteAsync(cancelPath)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.DeleteAsync(cancelPath)).StatusCode);
        Assert.Empty((await Json(marie, "/v1/my-reservations")).GetProperty("items").EnumerateArray());
        await Change(owner, list, "marie", true, ETag(_lists.Document(list.Id)));
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsync(path, null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.DeleteAsync(cancelPath)).StatusCode);
        var newToken = Assert.Single(_reservations.Items.Values).Token;
        Assert.Equal(HttpStatusCode.NoContent, (await marie.DeleteAsync($"{path}?token={newToken}")).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await alex.PostAsync(path, null)).StatusCode);
    }

    [Fact]
    public async Task ChangedGrantDuringReservationReadDoesNotReturnNames()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var wishId = _wishes.Items[list.Id][0].Id;
        await marie.PostAsync($"/v1/lists/{list.Id}/wishes/{wishId}/reservation", null);
        _reservations.BeforeList = () => _lists.RejectReplace = true;
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}/reservations")).StatusCode);
    }

    [Fact]
    public async Task OnlyGrantedRecipientsSeeReservationNamesAndTheirOwnStatus()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var stranger = Client("stranger");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        await Change(owner, list, "alex", true, ETag(_lists.Document(list.Id)));
        var wishId = _wishes.Items[list.Id][0].Id;
        var reservationsPath = $"/v1/lists/{list.Id}/reservations";
        Assert.Equal(HttpStatusCode.Created,
            (await marie.PostAsync($"/v1/lists/{list.Id}/wishes/{wishId}/reservation", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync(reservationsPath)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stranger.GetAsync(reservationsPath)).StatusCode);
        var mine = Assert.Single((await Json(marie, reservationsPath)).GetProperty("items").EnumerateArray());
        Assert.Equal(wishId, mine.GetProperty("wishId").GetString());
        Assert.True(mine.GetProperty("isMine").GetBoolean());
        Assert.Equal("marie", mine.GetProperty("displayName").GetString());
        Assert.False(string.IsNullOrEmpty(mine.GetProperty("token").GetString()));
        var theirs = Assert.Single((await Json(alex, reservationsPath)).GetProperty("items").EnumerateArray());
        Assert.False(theirs.GetProperty("isMine").GetBoolean());
        Assert.Equal("marie", theirs.GetProperty("displayName").GetString());
        Assert.Equal(JsonValueKind.Null, theirs.GetProperty("token").ValueKind);
        await Change(owner, list, "alex", false, ETag(_lists.Document(list.Id)));
        Assert.Equal(HttpStatusCode.NotFound, (await alex.GetAsync(reservationsPath)).StatusCode);
    }

    [Fact]
    public async Task OnlyOneConnectedRecipientCanReserveAndOwnerCannot()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var stranger = Client("stranger");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        await Change(owner, list, "alex", true, ETag(_lists.Document(list.Id)));
        var wishId = _wishes.Items[list.Id][0].Id;
        var path = $"/v1/lists/{list.Id}/wishes/{wishId}/reservation";
        Assert.Equal(HttpStatusCode.NotFound, (await owner.PostAsync(path, null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stranger.PostAsync(path, null)).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await marie.PostAsync(path, null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await alex.PostAsync(path, null)).StatusCode);
        var reservation = Assert.Single(_reservations.Items.Values);
        Assert.Equal(Id("marie"), reservation.ReserverId);
        Assert.Equal("nothing", reservation.Visibility);
    }

    [Fact]
    public async Task ConcurrentReservationsDoNotReplaceTheWinner()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        await Change(owner, list, "alex", true, ETag(_lists.Document(list.Id)));
        var wishId = _wishes.Items[list.Id][0].Id;
        var path = $"/v1/lists/{list.Id}/wishes/{wishId}/reservation";
        var results = await Task.WhenAll(marie.PostAsync(path, null), alex.PostAsync(path, null));
        Assert.Single(results, r => r.StatusCode == HttpStatusCode.Created);
        Assert.Single(results, r => r.StatusCode == HttpStatusCode.Conflict);
        Assert.Single(_reservations.Items);
    }

    [Fact]
    public async Task MarieOnlySeesGrantedWishesAndRevocationHidesDiscoveryAndDetail()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        using var stranger = Client("stranger");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var list = List();
        var privateList = List("Secret");
        Assert.DoesNotContain((await Json(owner, $"/v1/lists/{list.Id}/sharing")).GetProperty("items").EnumerateArray(), i => i.GetProperty("shared").GetBoolean());
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, list, "marie", true, ETag(list))).StatusCode);
        var detailResponse = await marie.GetAsync($"/v1/lists/{list.Id}");
        Assert.Equal(HttpStatusCode.OK, detailResponse.StatusCode);
        Assert.True(detailResponse.Headers.CacheControl?.NoStore);
        var detail = JsonDocument.Parse(await detailResponse.Content.ReadAsStringAsync()).RootElement;
        var wish = Assert.Single(detail.GetProperty("wishes").EnumerateArray());
        Assert.Equal("Livre", wish.GetProperty("name").GetString());
        Assert.Equal("Édition française", wish.GetProperty("notes").GetString());
        Assert.Equal("https://example.com/livre", wish.GetProperty("links")[0].GetString());
        var payload = detail.GetRawText();
        Assert.DoesNotContain("reservation", payload, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("ownerId", payload);
        Assert.DoesNotContain("grants", payload);
        Assert.DoesNotContain("@example.com", payload);
        Assert.Equal(list.Id, Assert.Single((await Json(marie, "/v1/shared-lists")).GetProperty("items").EnumerateArray()).GetProperty("id").GetString());
        foreach (var denied in new[] { alex, stranger })
        {
            Assert.Equal(HttpStatusCode.NotFound, (await denied.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
            Assert.Empty((await Json(denied, "/v1/shared-lists")).GetProperty("items").EnumerateArray());
        }
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{privateList.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await owner.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, list, "marie", false, ETag(_lists.Document(list.Id)))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        Assert.Empty((await Json(marie, "/v1/shared-lists")).GetProperty("items").EnumerateArray());
        Assert.Equal(HttpStatusCode.OK, (await owner.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
    }

    [Fact]
    public async Task SharedRecipientsCannotManageGrantsOrWriteWishes()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}/sharing")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Change(marie, list, "owner", true, ETag(_lists.Document(list.Id)))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Change(marie, list, "marie", false, ETag(_lists.Document(list.Id)))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.PostAsJsonAsync($"/v1/lists/{list.Id}/wishes", new { name = "Injected" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.DeleteAsync($"/v1/lists/{list.Id}")).StatusCode);
    }

    [Fact]
    public async Task ConnectionDiscoveryRequiresVerifiedBoundIdentityNotProfileEmail()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var item = Assert.Single((await Json(owner, "/v1/connections")).GetProperty("items").EnumerateArray());
        Assert.Equal(Id("marie"), item.GetProperty("id").GetString());
        Assert.Equal("marie", item.GetProperty("displayName").GetString());
        Assert.False(string.IsNullOrEmpty(item.GetProperty("version").GetString()));
        Assert.Equal(3, item.EnumerateObject().Count());
        using var impostor = Client("impostor", email: "owner@example.com");
        Assert.Empty((await Json(impostor, "/v1/connections")).GetProperty("items").EnumerateArray());
        using var changed = Client("owner", email: "new@example.com");
        Assert.Empty((await Json(changed, "/v1/connections")).GetProperty("items").EnumerateArray());
        using var unverified = Client("owner", false);
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.GetAsync("/v1/connections")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await unverified.GetAsync("/v1/shared-lists")).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await _factory.CreateClient().GetAsync("/v1/shared-lists")).StatusCode);
    }

    [Fact]
    public async Task GrantsRequireConnectedTargetsAndIfMatchAndRemainPrivateOnRefusal()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        var list = List();
        Assert.Equal((HttpStatusCode)428, (await Change(owner, list, "marie", true, null)).StatusCode);
        Assert.Equal(HttpStatusCode.PreconditionFailed, (await Change(owner, list, "marie", true, "\"stale\"")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await Change(owner, list, "marie", true, ETag(list))).StatusCode);
        await owner.PostAsJsonAsync("/v1/invitations", new { email = "marie@example.com" });
        Assert.Equal(HttpStatusCode.Conflict, (await Change(owner, list, "marie", true, ETag(list))).StatusCode);
        Assert.Empty(_lists.Document(list.Id).Grants);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task ConcurrentDuplicatesHaveOneWinnerAndSafeRetry(bool share)
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        if (!share) await Change(owner, list, "marie", true, ETag(list));
        var etag = ETag(_lists.Document(list.Id));
        using var start = new ManualResetEventSlim(false);
        var tasks = Enumerable.Range(0, 20).Select(_ => Task.Run(async () =>
        {
            start.Wait();
            return await Change(owner, list, "marie", share, etag);
        })).ToArray();
        start.Set();
        var responses = await Task.WhenAll(tasks);
        Assert.Single(responses, r => r.StatusCode == HttpStatusCode.NoContent);
        Assert.Equal(19, responses.Count(r => r.StatusCode == HttpStatusCode.PreconditionFailed));
        var current = _lists.Document(list.Id);
        Assert.Equal(share ? new[] { Id("marie") } : [], current.Grants);
        var duplicate = await Change(owner, list, "marie", share, ETag(current));
        Assert.Equal(HttpStatusCode.NoContent, duplicate.StatusCode);
        Assert.Equal(ETag(current), duplicate.Headers.ETag?.Tag);
    }

    [Fact]
    public async Task ConcurrentDifferentGrantsDoNotLoseUpdates()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        using var alex = Client("alex");
        await Connect(owner, marie, "marie");
        await Connect(owner, alex, "alex");
        var list = List();
        var replies = await Task.WhenAll(Change(owner, list, "marie", true, ETag(list)), Change(owner, list, "alex", true, ETag(list)));
        Assert.Single(replies, r => r.StatusCode == HttpStatusCode.NoContent);
        var loser = replies[0].StatusCode == HttpStatusCode.PreconditionFailed ? "marie" : "alex";
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, list, loser, true, ETag(_lists.Document(list.Id)))).StatusCode);
        Assert.Equal(2, _lists.Document(list.Id).Grants.Count);
    }

    [Fact]
    public async Task RevocationDuringWishReadFencesPayloadAndStaleDiscoveryIsReauthorized()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var replacements = _lists.ReplaceCalls;
        _wishes.BeforeRead = () => _lists.Seed(_lists.Document(list.Id) with { Grants = [], UpdatedAt = _clock.Now.AddSeconds(1) });
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        Assert.Equal(replacements + 1, _lists.ReplaceCalls);
        _lists.StaleCandidate = list with { Grants = [Id("marie")] };
        Assert.Empty((await Json(marie, "/v1/shared-lists")).GetProperty("items").EnumerateArray());
        Assert.Empty(_lists.Document(list.Id).Grants);
    }

    [Fact]
    public async Task OwnerDetailReadsDoNotReplaceListOrChangeCosmosETagEvenWhenReplacementsWouldFail()
    {
        using var owner = Client("owner");
        var list = List();
        var before = await _lists.FindAsync(list.Id, default);
        _lists.RejectReplace = true;
        for (var i = 0; i < 2; i++)
        {
            var response = await owner.GetAsync($"/v1/lists/{list.Id}");
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            Assert.True(response.Headers.CacheControl?.NoStore);
            using var detail = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
            Assert.Equal("Livre", Assert.Single(detail.RootElement.GetProperty("wishes").EnumerateArray()).GetProperty("name").GetString());
        }
        Assert.Equal(0, _lists.ReplaceCalls);
        Assert.Equal(before!.ETag, (await _lists.FindAsync(list.Id, default))!.ETag);
    }

    [Fact]
    public async Task SuccessfulRecipientDetailStillPerformsConditionalListReplacement()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var replacements = _lists.ReplaceCalls;
        var before = await _lists.FindAsync(list.Id, default);
        Assert.Equal(HttpStatusCode.OK, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        Assert.Equal(replacements + 1, _lists.ReplaceCalls);
        Assert.NotEqual(before!.ETag, (await _lists.FindAsync(list.Id, default))!.ETag);
    }

    [Fact]
    public async Task InactiveConnectionOrDeletingListNeverGrantsReadButOwnerCanRevokeOrphan()
    {
        using var owner = Client("owner");
        using var marie = Client("marie");
        await Connect(owner, marie, "marie");
        var list = List();
        await Change(owner, list, "marie", true, ETag(list));
        var relationship = Assert.Single(_relationships.Documents);
        var stored = await _relationships.FindAsync(relationship.Id, default);
        await _relationships.TryReplaceAsync(relationship with { Status = "removed" }, stored!.ETag, default);
        Assert.Equal(HttpStatusCode.NotFound, (await marie.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        var orphan = Assert.Single((await Json(owner, $"/v1/lists/{list.Id}/sharing")).GetProperty("items").EnumerateArray());
        Assert.Equal(JsonValueKind.Null, orphan.GetProperty("displayName").ValueKind);
        Assert.Equal(HttpStatusCode.NoContent, (await Change(owner, list, "marie", false, ETag(_lists.Document(list.Id)))).StatusCode);
        var deleting = List(status: "deleting");
        Assert.Equal(HttpStatusCode.NotFound, (await Change(owner, deleting, "marie", true, ETag(deleting))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await owner.GetAsync($"/v1/lists/{deleting.Id}")).StatusCode);
    }

    [Fact]
    public async Task SharedDiscoveryAttributesSameNamedListsToCurrentConnectedOwnerNamesOnly()
    {
        using var viewer = Client("viewer");
        using var marie = Client("marie");
        using var alex = Client("alex");
        await Connect(marie, viewer, "viewer", "marie");
        await Connect(alex, viewer, "viewer", "alex");
        await Profile("marie", "Marie");
        await Profile("alex", "Alex");
        var marieList = List("Noël", owner: "marie");
        var alexList = List("Noël", owner: "alex");
        var privateList = List("Secret", owner: "marie");
        await Change(marie, marieList, "viewer", true, ETag(marieList));
        await Change(alex, alexList, "viewer", true, ETag(alexList));

        var shared = (await Json(viewer, "/v1/shared-lists")).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal(2, shared.Count);
        Assert.Equal("Marie", shared.Single(i => i.GetProperty("id").GetString() == marieList.Id).GetProperty("ownerDisplayName").GetString());
        Assert.Equal("Alex", shared.Single(i => i.GetProperty("id").GetString() == alexList.Id).GetProperty("ownerDisplayName").GetString());
        foreach (var item in shared)
        {
            Assert.Equal("Noël", item.GetProperty("name").GetString());
            Assert.Equal(new[] { "createdAt", "etag", "id", "name", "ownerDisplayName", "updatedAt" },
                item.EnumerateObject().Select(p => p.Name).Order(StringComparer.Ordinal));
            Assert.DoesNotContain("@", item.GetRawText());
            Assert.DoesNotContain("reservation", item.GetRawText(), StringComparison.OrdinalIgnoreCase);
            Assert.DoesNotContain(Id("marie"), item.GetRawText());
            Assert.DoesNotContain(Id("alex"), item.GetRawText());
            Assert.NotEqual(privateList.Id, item.GetProperty("id").GetString());
        }

        await Profile("marie", "Marie actuelle");
        shared = (await Json(viewer, "/v1/shared-lists")).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal("Marie actuelle", shared.Single(i => i.GetProperty("id").GetString() == marieList.Id).GetProperty("ownerDisplayName").GetString());
        var owned = (await Json(marie, "/v1/lists")).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal(2, owned.Count);
        Assert.All(owned, i => Assert.Equal(new[] { "createdAt", "etag", "id", "name", "updatedAt" },
            i.EnumerateObject().Select(p => p.Name).Order(StringComparer.Ordinal)));
        Assert.False((await Json(marie, $"/v1/lists/{marieList.Id}")).TryGetProperty("ownerDisplayName", out _));

        await Profile("alex", "Alex", "deleted");
        var remaining = Assert.Single((await Json(viewer, "/v1/shared-lists")).GetProperty("items").EnumerateArray());
        Assert.Equal(marieList.Id, remaining.GetProperty("id").GetString());
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public async Task SharedDiscoveryReturnsNullForMissingNamesWithoutEmailFallback(string? name)
    {
        using var owner = Client("owner");
        using var viewer = Client("viewer");
        await Connect(owner, viewer, "viewer");
        await Profile("owner", name);
        var list = List("Noël");
        await Change(owner, list, "viewer", true, ETag(list));
        var item = Assert.Single((await Json(viewer, "/v1/shared-lists")).GetProperty("items").EnumerateArray());
        Assert.Equal(JsonValueKind.Null, item.GetProperty("ownerDisplayName").ValueKind);
        Assert.DoesNotContain("@", item.GetRawText());
    }

    [Fact]
    public async Task DiscoveryFenceDoesNotExposeNameWhenRevocationWins()
    {
        using var owner = Client("owner");
        using var viewer = Client("viewer");
        await Connect(owner, viewer, "viewer");
        await Profile("owner", "Marie");
        var list = List("Noël");
        await Change(owner, list, "viewer", true, ETag(list));
        _lists.BeforeReplace = () => _lists.Seed(_lists.Document(list.Id) with { Grants = [] });
        var result = await Json(viewer, "/v1/shared-lists");
        Assert.Empty(result.GetProperty("items").EnumerateArray());
        Assert.DoesNotContain("Marie", result.GetRawText());
    }

    private static async Task<JsonElement> Json(HttpClient client, string route)
    {
        var response = await client.GetAsync(route);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.True(response.Headers.CacheControl?.NoStore);
        using var json = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return json.RootElement.Clone();
    }

    private sealed class Factory(InMemoryUserStore users, InMemoryRelationshipStore relationships,
        SharingListStore lists, SharingWishStore wishes, SharingReservationStore reservations,
        SharingReportStore reports, SharingPurchaseStore purchases, MemoryEventStore events,
        MemoryEventPollStore polls, TimeProvider clock) : WebApplicationFactory<Program>
    {
        protected override IHost CreateHost(IHostBuilder builder)
        {
            builder.UseEnvironment("Development");
            builder.ConfigureHostConfiguration(config => config.AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["Auth:Issuer"] = $"https://securetoken.google.com/{Project}",
                ["Auth:Audience"] = Project,
                ["Auth:ProjectId"] = Project,
                ["FIREBASE_AUTH_EMULATOR_HOST"] = "127.0.0.1:9099",
            }));
            return base.CreateHost(builder);
        }
        protected override void ConfigureWebHost(IWebHostBuilder builder) => builder.ConfigureServices(services =>
        {
            services.Replace(ServiceDescriptor.Singleton<IUserStore>(users));
            services.Replace(ServiceDescriptor.Singleton<IRelationshipStore>(relationships));
            services.Replace(ServiceDescriptor.Singleton<IListStore>(lists));
            services.Replace(ServiceDescriptor.Singleton<IWishStore>(wishes));
            services.Replace(ServiceDescriptor.Singleton<IReservationStore>(reservations));
            services.Replace(ServiceDescriptor.Singleton<ISharedPurchaseStore>(purchases));
            services.Replace(ServiceDescriptor.Singleton<IReportStore>(reports));
            services.Replace(ServiceDescriptor.Singleton<IEventStore>(events));
            services.Replace(ServiceDescriptor.Singleton<IEventPollStore>(polls));
            services.Replace(ServiceDescriptor.Singleton(clock));
        });
    }

    private sealed class MemoryEventPollStore(MemoryEventStore events) : IEventPollStore
    {
        private readonly Dictionary<string, StoredEventPoll> _items = new();
        private int _version;
        public bool RejectWrites { get; set; }
        public Task<StoredEventPoll> CreateAsync(EventPollDocument poll, CancellationToken ct)
        {
            var stored = new StoredEventPoll(poll, (++_version).ToString());
            _items.Add(poll.Id, stored);
            return Task.FromResult(stored);
        }
        public Task<StoredEventPoll?> FindAsync(string id, CancellationToken ct) =>
            Task.FromResult(_items.GetValueOrDefault(id));
        public Task<IReadOnlyList<string>> FindIdsByParticipantAsync(string userId, CancellationToken ct) =>
            Task.FromResult<IReadOnlyList<string>>(_items.Values.Where(p => p.Poll.ParticipantIds.Contains(userId))
                .Select(p => p.Poll.Id).ToArray());
        public Task<bool> TryReplaceAsync(StoredEventPoll current, EventPollDocument updated, CancellationToken ct)
        {
            if (RejectWrites || !_items.TryGetValue(current.Poll.Id, out var item) || item.ETag != current.ETag)
                return Task.FromResult(false);
            _items[current.Poll.Id] = new StoredEventPoll(updated, (++_version).ToString());
            return Task.FromResult(true);
        }
        public async Task<bool> TryFinalizeAsync(StoredEventPoll current, EventDocument result, CancellationToken ct)
        {
            if (RejectWrites || !_items.TryGetValue(current.Poll.Id, out var item) || item.ETag != current.ETag)
                return false;
            _items.Remove(current.Poll.Id);
            await events.CreateAsync(result, ct);
            return true;
        }
    }

    private sealed class MemoryEventStore : IEventStore
    {
        private readonly Dictionary<string, StoredEvent> _items = new();
        private int _version;
        public bool RejectFence { get; set; }
        public Task<StoredEvent> CreateAsync(EventDocument item, CancellationToken ct)
        {
            var stored = new StoredEvent(item, (++_version).ToString());
            _items.Add(item.Id, stored);
            return Task.FromResult(stored);
        }
        public Task<StoredEvent?> FindAsync(string id, CancellationToken ct) =>
            Task.FromResult(_items.GetValueOrDefault(id));
        public Task<IReadOnlyList<string>> FindIdsByParticipantAsync(string userId, CancellationToken ct) =>
            Task.FromResult<IReadOnlyList<string>>(_items.Values.Where(e => e.Event.ParticipantIds.Contains(userId))
                .Select(e => e.Event.Id).ToArray());
        public Task<bool> TryFenceAsync(StoredEvent item, CancellationToken ct)
        {
            if (RejectFence || !_items.TryGetValue(item.Event.Id, out var current) || current.ETag != item.ETag)
                return Task.FromResult(false);
            _items[item.Event.Id] = item with { ETag = (++_version).ToString() };
            return Task.FromResult(true);
        }
        public Task<bool> TryAssignDrawAsync(StoredEvent item, string occurrence, IReadOnlyDictionary<string, string> assignments, CancellationToken ct)
        {
            if (RejectFence || !_items.TryGetValue(item.Event.Id, out var current) ||
                current.ETag != item.ETag || current.Event.Draws?.ContainsKey(occurrence) == true)
                return Task.FromResult(false);
            var draws = current.Event.Draws is null
                ? new Dictionary<string, IReadOnlyDictionary<string, string>>(StringComparer.Ordinal)
                : new Dictionary<string, IReadOnlyDictionary<string, string>>(current.Event.Draws, StringComparer.Ordinal);
            draws.Add(occurrence, assignments);
            _items[item.Event.Id] = new StoredEvent(current.Event with { Draws = draws }, (++_version).ToString());
            return Task.FromResult(true);
        }
    }

    private sealed class SharingReportStore : IReportStore
    {
        public List<ReportDocument> Items { get; } = [];
        public bool Fail { get; set; }
        public Task<IReadOnlyList<ReportDocument>> ListByReporterAsync(string reporterId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<ReportDocument>>(Items.Where(r => r.ReporterId == reporterId).ToList());
        public Task CreateAsync(ReportDocument report, CancellationToken cancellationToken)
        {
            if (Fail) throw new InvalidOperationException("Report storage unavailable.");
            Items.Add(report);
            return Task.CompletedTask;
        }
    }

    private sealed class SharingPurchaseStore(SharingListStore lists, SharingReservationStore reservations) : ISharedPurchaseStore
    {
        private readonly Dictionary<string, StoredPurchase> _items = new();
        private int _version;
        public bool RejectWrites { get; set; }
        public bool RejectFence { get; set; }

        public void Seed(SharedPurchaseDocument purchase) => _items[purchase.Id] = new(purchase, $"\"p{++_version}\"");

        public Task<StoredPurchaseReservation?> FindReservationAsync(string listId, string wishId, CancellationToken ct)
        {
            var reservation = reservations.Items.GetValueOrDefault("res:" + wishId);
            return Task.FromResult(reservation?.ListId == listId
                ? new StoredPurchaseReservation(reservation, ReservationVersion(reservation)) : null);
        }

        public Task<StoredPurchase?> FindAsync(string listId, string purchaseId, CancellationToken ct)
        {
            var purchase = _items.GetValueOrDefault(purchaseId);
            return Task.FromResult(purchase?.Purchase.ListId == listId ? purchase : null);
        }

        public Task<IReadOnlyList<SharedPurchaseDocument>> FindForUserAsync(string userId, CancellationToken ct) =>
            Task.FromResult<IReadOnlyList<SharedPurchaseDocument>>(_items.Values.Select(p => p.Purchase)
                .Where(p => p.ReserverId == userId || p.Participants.Any(x => x.UserId == userId)).ToList());

        public async Task<bool> TryCreateAsync(StoredList list, StoredWish wish, StoredPurchaseReservation reservation,
            SharedPurchaseDocument purchase, CancellationToken ct)
        {
            if (RejectWrites || (await lists.FindAsync(list.List.Id, ct))?.ETag != list.ETag ||
                (await FindReservationAsync(list.List.Id, wish.Wish.Id, ct))?.ETag != reservation.ETag ||
                reservation.Reservation.PurchaseId is not null || _items.ContainsKey(purchase.Id))
                return false;
            reservations.Items[reservation.Reservation.Id] = reservation.Reservation with { PurchaseId = purchase.Id };
            Seed(purchase);
            return true;
        }

        public async Task<bool> TryReplaceAsync(StoredList list, StoredPurchaseReservation reservation, StoredPurchase current,
            SharedPurchaseDocument updated, CancellationToken ct)
        {
            if (RejectWrites || current.Purchase.Settled ||
                (await lists.FindAsync(list.List.Id, ct))?.ETag != list.ETag ||
                (await FindReservationAsync(list.List.Id, current.Purchase.WishId, ct))?.ETag != reservation.ETag ||
                (await FindAsync(list.List.Id, current.Purchase.Id, ct))?.ETag != current.ETag)
                return false;
            Seed(updated);
            return true;
        }

        public async Task<bool> TryFenceActiveAsync(StoredList list, StoredPurchaseReservation reservation,
            StoredPurchase current, CancellationToken ct) =>
            !RejectFence && (await lists.FindAsync(list.List.Id, ct))?.ETag == list.ETag &&
            (await FindReservationAsync(list.List.Id, current.Purchase.WishId, ct))?.ETag == reservation.ETag &&
            (await FindAsync(list.List.Id, current.Purchase.Id, ct))?.ETag == current.ETag;

        public async Task<bool> TryFenceAsync(StoredPurchase current, CancellationToken ct) =>
            !RejectFence && (await FindAsync(current.Purchase.ListId, current.Purchase.Id, ct))?.ETag == current.ETag;

        private static string ReservationVersion(ReservationDocument r) => $"{r.Token}:{r.Visibility}:{r.PurchaseId}";
    }

    private sealed class SharingListStore : IListStore
    {
        private readonly object _gate = new();
        private readonly Dictionary<string, StoredList> _data = new();
        private long _version;
        public int ReplaceCalls { get; private set; }
        public bool RejectReplace { get; set; }
        public Action? BeforeReplace { get; set; }
        public Action? BeforeFind { get; set; }
        public ListDocument? StaleCandidate { get; set; }
        public void Seed(ListDocument list) { lock (_gate) _data[list.Id] = new(list, $"\"v{++_version}\""); }
        public ListDocument Document(string id) { lock (_gate) return _data[id].List; }
        public Task<StoredList?> FindAsync(string id, CancellationToken ct)
        {
            lock (_gate)
            {
                BeforeFind?.Invoke();
                return Task.FromResult(_data.GetValueOrDefault(id));
            }
        }
        public Task<IReadOnlyList<StoredList>> ListActiveByOwnerAsync(string id, CancellationToken ct)
        { lock (_gate) return Task.FromResult<IReadOnlyList<StoredList>>(_data.Values.Where(s => s.List.OwnerId == id && s.List.Status == "active").ToList()); }
        public Task<IReadOnlyList<StoredList>> ListActiveGrantedToAsync(string id, CancellationToken ct)
        { lock (_gate) return Task.FromResult<IReadOnlyList<StoredList>>(StaleCandidate is { } stale ? [new(stale, "")] : _data.Values.Where(s => s.List.Grants.Contains(id) && s.List.Status == "active").ToList()); }
        public Task<int> CountActiveByOwnerAsync(string id, CancellationToken ct)
        { lock (_gate) return Task.FromResult(_data.Values.Count(s => s.List.OwnerId == id && s.List.Status == "active")); }
        public Task<StoredList> CreateAsync(ListDocument list, CancellationToken ct)
        { lock (_gate) { Seed(list); return Task.FromResult(_data[list.Id]); } }
        public Task<ListReplaceOutcome> TryReplaceAsync(ListDocument list, string etag, CancellationToken ct)
        {
            lock (_gate)
            {
                ReplaceCalls++;
                var hook = BeforeReplace;
                BeforeReplace = null;
                hook?.Invoke();
                if (RejectReplace) return Task.FromResult(new ListReplaceOutcome(null, false));
                if (!_data.TryGetValue(list.Id, out var current)) return Task.FromResult(new ListReplaceOutcome(null, true));
                if (current.ETag != etag) return Task.FromResult(new ListReplaceOutcome(null, false));
                Seed(list);
                return Task.FromResult(new ListReplaceOutcome(_data[list.Id], false));
            }
        }
        public Task<IReadOnlyList<string>> ListChildIdsAsync(string id, CancellationToken ct) => Task.FromResult<IReadOnlyList<string>>([]);
        public Task DeleteManyAsync(string id, IReadOnlyList<string> ids, CancellationToken ct) => Task.CompletedTask;
        public Task DeleteIfExistsAsync(string id, string child, CancellationToken ct) { lock (_gate) _data.Remove(child); return Task.CompletedTask; }
    }

    private sealed class SharingWishStore : IWishStore
    {
        public Dictionary<string, IReadOnlyList<WishDocument>> Items { get; } = new();
        public Action? BeforeRead { get; set; }
        public Task<IReadOnlyList<StoredWish>> ListAsync(string id, CancellationToken ct)
        {
            var hook = BeforeRead; BeforeRead = null; hook?.Invoke();
            return Task.FromResult<IReadOnlyList<StoredWish>>(Items[id].Select(w => new StoredWish(w, "\"wish\"")).ToList());
        }
        public Task<int> CountAsync(string id, CancellationToken ct) => Task.FromResult(Items[id].Count);
        public Task<StoredWish?> FindAsync(string id, string wish, CancellationToken ct) =>
            Task.FromResult(Items.TryGetValue(id, out var items)
                ? items.Where(w => w.Id == wish).Select(w => new StoredWish(w, "\"wish\"")).FirstOrDefault()
                : null);
        public Task<StoredWish> CreateAsync(WishDocument wish, CancellationToken ct) => throw new NotSupportedException();
        public Task<WishReplaceOutcome> TryReplaceAsync(WishDocument wish, string etag, CancellationToken ct) => throw new NotSupportedException();
        public Task<bool> DeleteWithReservationAsync(string listId, string wishId, CancellationToken ct) => throw new NotSupportedException();
    }

    private sealed class SharingReservationStore : IReservationStore
    {
        private readonly object _gate = new();
        public Dictionary<string, ReservationDocument> Items { get; } = new();
        public Action? BeforeList { get; set; }
        public Task<IReadOnlyList<ReservationDocument>> ListVisibleForOwnerAsync(string listId, CancellationToken cancellationToken)
        {
            lock (_gate)
                return Task.FromResult<IReadOnlyList<ReservationDocument>>(Items.Values.Where(r => r.ListId == listId && r.Visibility is "anonymous" or "full").ToList());
        }
        public Task<bool> TrySetVisibilityAsync(string listId, string wishId, string reserverId, string token, string visibility, CancellationToken cancellationToken)
        {
            lock (_gate)
            {
                var key = "res:" + wishId;
                if (!Items.TryGetValue(key, out var item) || item.ListId != listId || item.ReserverId != reserverId || item.Token != token)
                    return Task.FromResult(false);
                Items[key] = item with { Visibility = visibility };
                return Task.FromResult(true);
            }
        }
        public Task<IReadOnlyList<ReservationDocument>> ListForReserverAsync(string reserverId, CancellationToken cancellationToken)
        {
            lock (_gate)
                return Task.FromResult<IReadOnlyList<ReservationDocument>>(Items.Values.Where(r => r.ReserverId == reserverId).ToList());
        }
        public Task<bool> TryCancelAsync(string listId, string wishId, string reserverId, string token, CancellationToken cancellationToken)
        {
            lock (_gate)
            {
                var key = "res:" + wishId;
                if (!Items.TryGetValue(key, out var item) || item.ListId != listId || item.ReserverId != reserverId || item.Token != token)
                    return Task.FromResult(false);
                Items.Remove(key);
                return Task.FromResult(true);
            }
        }
        public Task<IReadOnlyList<ReservationDocument>> ListAsync(string listId, CancellationToken cancellationToken)
        {
            lock (_gate)
            {
                BeforeList?.Invoke();
                return Task.FromResult<IReadOnlyList<ReservationDocument>>(Items.Values.Where(r => r.ListId == listId).ToList());
            }
        }
        public Task<ReservationCreateOutcome> TryCreateAsync(
            StoredList list, StoredWish wish, ReservationDocument reservation, CancellationToken cancellationToken)
        {
            lock (_gate)
            {
                if (!Items.TryAdd(reservation.Id, reservation))
                {
                    return Task.FromResult(ReservationCreateOutcome.AlreadyReserved);
                }
                return Task.FromResult(ReservationCreateOutcome.Created);
            }
        }
    }
}
