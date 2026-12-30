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
/// Tests for DELETE /v1/lists/{listId} and hide-first cascade,
/// over HTTP through the real pipeline with a shared in-memory partition store.
/// </summary>
public sealed class ListDeletionEndpointTests : IDisposable
{
    private const string ProjectId = "demo-gifto";

    private readonly InMemoryUserStore _users = new();
    private readonly InMemoryPartitionStore _store = new();
    private readonly TestClock _clock = new();
    private readonly DeleteApiFactory _factory;

    public ListDeletionEndpointTests()
    {
        _factory = new DeleteApiFactory(_users, _store, _clock);
    }

    public void Dispose() => _factory.Dispose();

    [Fact]
    public async Task Delete_EmptyList_Returns204EmptyBody_AndRemovesItFromAllReads()
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));

        var response = await Delete(client, list.Id, ETagOf(list));

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        Assert.Equal("", await response.Content.ReadAsStringAsync());
        Assert.Empty(await Items(client));
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/v1/lists/{list.Id}")).StatusCode);
        Assert.Empty(_store.PartitionDocumentIds(list.Id));
    }

    [Fact]
    public async Task Delete_ListWithWishes_Returns204_AndRemovesEveryWishFromPartition()
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));
        _store.SeedWish(Wish(list.Id, "Livre", At(2)));
        _store.SeedWish(Wish(list.Id, "Tasse", At(3)));

        var response = await Delete(client, list.Id, ETagOf(list));

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        Assert.Empty(_store.PartitionDocumentIds(list.Id));
    }

    [Fact]
    public async Task Delete_BlindOwner_ResponseWithSeededReservationsIsIdenticalToWithout()
    {
        var (client, owner) = OnboardedClient();
        var plain = _store.SeedList(List(owner, "Sans", At(1)));
        _store.SeedWish(Wish(plain.Id, "Livre", At(2)));

        var reserved = _store.SeedList(List(owner, "Avec", At(3)) with { Grants = ["grantee-1"] });
        var reservedWish = _store.SeedWish(Wish(reserved.Id, "Jeu", At(4)));
        _store.SeedReservation(reserved.Id, reservedWish.Id);

        var withoutRes = await Delete(client, plain.Id, ETagOf(plain));
        var withRes = await Delete(client, reserved.Id, ETagOf(reserved));

        Assert.Equal(HttpStatusCode.NoContent, withoutRes.StatusCode);
        Assert.Equal(withoutRes.StatusCode, withRes.StatusCode);
        Assert.Equal(await withoutRes.Content.ReadAsStringAsync(), await withRes.Content.ReadAsStringAsync());
        Assert.Equal(
            withoutRes.Headers.Select(h => h.Key).Order(StringComparer.Ordinal),
            withRes.Headers.Select(h => h.Key).Order(StringComparer.Ordinal));
        Assert.Empty(_store.PartitionDocumentIds(reserved.Id));
    }

    [Fact]
    public async Task Delete_HideFirst_InterruptedCascadeHidesListFrees50Cap_AndOwnerRetryFinishesIt()
    {
        var (client, owner) = OnboardedClient();
        var target = _store.SeedList(List(owner, "Noël", At(0)));
        var wish = _store.SeedWish(Wish(target.Id, "Livre", At(1)));
        _store.SeedReservation(target.Id, wish.Id);
        for (var i = 1; i < 50; i++)
        {
            _store.SeedList(List(owner, $"Liste {i}", At(i + 1)));
        }

        _store.FailNextCascade = true;
        var failed = await Delete(client, target.Id, ETagOf(target));

        Assert.Equal(HttpStatusCode.InternalServerError, failed.StatusCode);

        // Hidden immediately: status = deleting, deletingSince = now, updatedAt unchanged.
        var hidden = _store.ListDocument(target.Id);
        Assert.NotNull(hidden);
        Assert.Equal("deleting", hidden.Status);
        Assert.Equal(_clock.Now, hidden.DeletingSince);
        Assert.Equal(target.UpdatedAt, hidden.UpdatedAt);

        // Absent from GET /v1/lists, detail 404, wish routes 404.
        var lists = await Items(client);
        Assert.Equal(49, lists.Count);
        Assert.DoesNotContain(lists, item => item.GetProperty("id").GetString() == target.Id);
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/v1/lists/{target.Id}")).StatusCode);
        Assert.Equal(
            HttpStatusCode.NotFound,
            (await client.PostAsync(
                $"/v1/lists/{target.Id}/wishes",
                new StringContent("{\"name\":\"Autre\"}", Encoding.UTF8, "application/json"))).StatusCode);

        // 50-list cap slot is already freed.
        var created = await client.PostAsync(
            "/v1/lists",
            new StringContent("{\"name\":\"Nouvelle\"}", Encoding.UTF8, "application/json"));
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);

        // Owner retries DELETE (even with a stale If-Match): resumes cascade and returns 204.
        var resumed = await Delete(client, target.Id, "\"stale-etag\"");
        Assert.Equal(HttpStatusCode.NoContent, resumed.StatusCode);
        Assert.Empty(_store.PartitionDocumentIds(target.Id));
    }

    [Fact]
    public async Task CascadeAsync_OnAnInterruptedDeletingList_EmptiesThePartitionForHousekeeping()
    {
        var (client, owner) = OnboardedClient();
        var target = _store.SeedList(List(owner, "Noël", At(1)));
        var wish = _store.SeedWish(Wish(target.Id, "Livre", At(2)));
        _store.SeedReservation(target.Id, wish.Id);

        _store.FailNextCascade = true;
        var failed = await Delete(client, target.Id, ETagOf(target));
        Assert.Equal(HttpStatusCode.InternalServerError, failed.StatusCode);
        Assert.NotEmpty(_store.PartitionDocumentIds(target.Id));

        var service = _factory.Services.GetRequiredService<IListDeletionService>();
        await service.CascadeAsync(target.Id, CancellationToken.None);

        Assert.Empty(_store.PartitionDocumentIds(target.Id));
    }

    [Fact]
    public async Task Delete_AnotherPersonsList_Returns404_EvenWithStaleIfMatch_AndLeavesListAndWishesUnchanged()
    {
        var (client, _) = OnboardedClient();
        var otherOwner = UserIds.ForAuthUid(NewAuthUid());
        var otherList = _store.SeedList(List(otherOwner, "Autre", At(1)));
        var otherWish = _store.SeedWish(Wish(otherList.Id, "Livre", At(2)));

        var matching = await Delete(client, otherList.Id, ETagOf(otherList));
        var stale = await Delete(client, otherList.Id, "\"stale\"");
        var absent = await Delete(client, otherList.Id, ifMatch: null);

        Assert.Equal(HttpStatusCode.NotFound, matching.StatusCode);
        Assert.Equal("not_found", await ProblemField(matching, "code"));
        Assert.Equal(HttpStatusCode.NotFound, stale.StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, absent.StatusCode);
        Assert.Equal(otherList, _store.ListDocument(otherList.Id));
        Assert.Contains(otherWish.Id, _store.PartitionDocumentIds(otherList.Id));
    }

    [Fact]
    public async Task Delete_UnknownMalformedNonListOrRepeatAfterCompletion_Returns404()
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));
        var nonList = _store.SeedList(List(owner, "Souhait", At(2)) with { Type = "wish" });
        var otherStatus = _store.SeedList(List(owner, "Autre", At(3), status: "archived"));

        Assert.Equal(HttpStatusCode.NoContent, (await Delete(client, list.Id, ETagOf(list))).StatusCode);

        foreach (var id in new[] { Guid.NewGuid().ToString("D"), "not-a-uuid", nonList.Id, otherStatus.Id, list.Id })
        {
            var response = await Delete(client, id, ifMatch: null);
            Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
            Assert.Equal("not_found", await ProblemField(response, "code"));
        }
    }

    [Fact]
    public async Task Delete_NeverOnboarded_Returns403OnboardingRequired()
    {
        using var client = ClientFor(NewAuthUid());

        var response = await Delete(client, Guid.NewGuid().ToString("D"), ifMatch: null);

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("onboarding_required", await ProblemField(response, "code"));
    }

    [Fact]
    public async Task Delete_WithoutToken_Returns401()
    {
        using var client = _factory.CreateClient();

        var response = await Delete(client, Guid.NewGuid().ToString("D"), ifMatch: null);

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public async Task Delete_WithAbsentOrBlankIfMatch_Succeeds(string? ifMatch)
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));

        var response = await Delete(client, list.Id, ifMatch);

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        Assert.Empty(_store.PartitionDocumentIds(list.Id));
    }

    [Theory]
    [InlineData("\"stale\"")]
    [InlineData("*")]
    public async Task Delete_WithStaleOrStarIfMatch_Returns412_AndLeavesListUnchanged(string ifMatch)
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));

        var response = await Delete(client, list.Id, ifMatch);

        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Equal("precondition_failed", await ProblemField(response, "code"));
        Assert.Equal(list, _store.ListDocument(list.Id));
    }

    [Fact]
    public async Task Delete_AfterRenameWithOldETag_Returns412_AndLeavesListUnchanged()
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));
        var oldETag = ETagOf(list);
        _clock.Advance(TimeSpan.FromMinutes(1));

        var patchReq = new HttpRequestMessage(HttpMethod.Patch, $"/v1/lists/{list.Id}")
        {
            Content = new StringContent("{\"name\":\"No\u00EBl 2026\"}", Encoding.UTF8, "application/json"),
        };
        patchReq.Headers.TryAddWithoutValidation("If-Match", oldETag);
        Assert.Equal(HttpStatusCode.OK, (await client.SendAsync(patchReq)).StatusCode);

        var response = await Delete(client, list.Id, oldETag);

        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Equal("precondition_failed", await ProblemField(response, "code"));
        Assert.Equal("Noël 2026", _store.ListDocument(list.Id)?.Name);
    }

    [Fact]
    public async Task Delete_AfterWishAdded_SameListETagStillDeletes()
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));
        var etag = ETagOf(list);

        var addWish = await client.PostAsync(
            $"/v1/lists/{list.Id}/wishes",
            new StringContent("{\"name\":\"Livre\"}", Encoding.UTF8, "application/json"));
        Assert.Equal(HttpStatusCode.Created, addWish.StatusCode);

        var response = await Delete(client, list.Id, etag);

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        Assert.Empty(_store.PartitionDocumentIds(list.Id));
    }

    [Fact]
    public async Task Delete_WhenRenamedBetweenReadAndHide_ReReadsAndReturns412()
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));
        var etag = ETagOf(list);
        _store.BeforeReplace = () => _store.RenameInPlace(list.Id, "Noël 2026", _clock.Now.AddMinutes(1));

        var response = await Delete(client, list.Id, etag);

        Assert.Equal(HttpStatusCode.PreconditionFailed, response.StatusCode);
        Assert.Equal("Noël 2026", _store.ListDocument(list.Id)?.Name);
        Assert.Equal("active", _store.ListDocument(list.Id)?.Status);
    }

    [Fact]
    public async Task Delete_WhenDeletedBetweenReadAndHide_Returns404()
    {
        var (client, owner) = OnboardedClient();
        var list = _store.SeedList(List(owner, "Noël", At(1)));
        _store.BeforeReplace = () => _store.RemoveList(list.Id);

        var response = await Delete(client, list.Id, ETagOf(list));

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task Delete_WhenRequestTokenCancelledAfterHide_CascadeStillCompletes()
    {
        var owner = UserIds.ForAuthUid(NewAuthUid());
        var list = _store.SeedList(List(owner, "Noël", At(1)));
        _store.SeedWish(Wish(list.Id, "Livre", At(2)));
        using var cts = new CancellationTokenSource();
        _store.AfterHide = () => cts.Cancel();

        var service = _factory.Services.GetRequiredService<IListDeletionService>();
        var result = await service.DeleteAsync(list.Id, owner, ETagOf(list), cts.Token);

        Assert.Equal(ListDeletionResult.Deleted, result);
        Assert.Empty(_store.PartitionDocumentIds(list.Id));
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
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer",
            UnsignedTokens.EmailAccount(ProjectId, authUid, "Marie@Example.com", emailVerified: true));
        return client;
    }

    private static DateTimeOffset At(int minute) =>
        new(2026, 12, 25, 22, minute % 60, 0, TimeSpan.Zero);

    private static ListDocument List(string ownerId, string name, DateTimeOffset at, string status = "active")
    {
        var id = Guid.NewGuid().ToString("D");
        return new ListDocument(id, id, "list", ownerId, name, [], status, at, at);
    }

    private static WishDocument Wish(string listId, string name, DateTimeOffset at)
    {
        var id = Guid.NewGuid().ToString("D");
        return new WishDocument(id, listId, "wish", name, null, at, at);
    }

    private static string ETagOf(ListDocument list) => ListETag.For(list.Id, list.Name, list.UpdatedAt);

    private static Task<HttpResponseMessage> Delete(HttpClient client, string listId, string? ifMatch)
    {
        var request = new HttpRequestMessage(HttpMethod.Delete, $"/v1/lists/{listId}");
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

    private sealed class DeleteApiFactory(InMemoryUserStore users, InMemoryPartitionStore store, TimeProvider clock)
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
                services.Replace(ServiceDescriptor.Singleton<IListStore>(store));
                services.Replace(ServiceDescriptor.Singleton<IWishStore>(store));
                services.Replace(ServiceDescriptor.Singleton(clock));
            });
        }
    }

    private sealed class InMemoryPartitionStore : IListStore, IWishStore
    {
        private readonly Dictionary<string, StoredList> _lists = new();
        private readonly Dictionary<(string ListId, string WishId), StoredWish> _wishes = new();
        private readonly HashSet<(string ListId, string ResId)> _reservations = [];
        private int _version;

        public Task<IReadOnlyList<StoredList>> ListActiveGrantedToAsync(string viewerId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<StoredList>>(_lists.Values
                .Where(s => s.List.Type == "list" && s.List.Status == "active" && s.List.Grants.Contains(viewerId)).ToList());

        public Action? BeforeReplace { get; set; }
        public Action? AfterHide { get; set; }
        public bool FailNextCascade { get; set; }

        public ListDocument SeedList(ListDocument list)
        {
            _lists[list.Id] = new StoredList(list, NextETag());
            return list;
        }

        public WishDocument SeedWish(WishDocument wish)
        {
            _wishes[(wish.ListId, wish.Id)] = new StoredWish(wish, NextETag());
            return wish;
        }

        public void SeedReservation(string listId, string wishId) =>
            _reservations.Add((listId, "res:" + wishId));

        public ListDocument? ListDocument(string id) =>
            _lists.TryGetValue(id, out var stored) ? stored.List : null;

        public void RenameInPlace(string id, string newName, DateTimeOffset updatedAt)
        {
            var current = _lists[id];
            _lists[id] = new StoredList(current.List with { Name = newName, UpdatedAt = updatedAt }, NextETag());
        }

        public void RemoveList(string id) => _lists.Remove(id);

        public IReadOnlyList<string> PartitionDocumentIds(string listId)
        {
            var ids = new List<string>();
            if (_lists.ContainsKey(listId))
            {
                ids.Add(listId);
            }

            ids.AddRange(_wishes.Keys.Where(k => k.ListId == listId).Select(k => k.WishId));
            ids.AddRange(_reservations.Where(r => r.ListId == listId).Select(r => r.ResId));
            return ids;
        }

        public Task<IReadOnlyList<StoredList>> ListActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<StoredList>>(
                _lists.Values.Where(s => s.List.Type == "list" && s.List.OwnerId == ownerId && s.List.Status == "active").ToList());

        public Task<int> CountActiveByOwnerAsync(string ownerId, CancellationToken cancellationToken) =>
            Task.FromResult(_lists.Values.Count(s => s.List.Type == "list" && s.List.OwnerId == ownerId && s.List.Status == "active"));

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
            var hook = BeforeReplace;
            BeforeReplace = null;
            hook?.Invoke();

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

            if (list.Status == "deleting")
            {
                var after = AfterHide;
                AfterHide = null;
                after?.Invoke();
            }

            return Task.FromResult(new ListReplaceOutcome(replaced, NotFound: false));
        }

        public Task<IReadOnlyList<string>> ListChildIdsAsync(string listId, CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();
            if (FailNextCascade)
            {
                FailNextCascade = false;
                throw new InvalidOperationException("Simulated cascade failure.");
            }

            var ids = new List<string>();
            ids.AddRange(_wishes.Keys.Where(k => k.ListId == listId).Select(k => k.WishId));
            ids.AddRange(_reservations.Where(r => r.ListId == listId).Select(r => r.ResId));
            return Task.FromResult<IReadOnlyList<string>>(ids);
        }

        public Task DeleteManyAsync(string listId, IReadOnlyList<string> ids, CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();
            foreach (var id in ids)
            {
                _wishes.Remove((listId, id));
                _reservations.Remove((listId, id));
            }

            return Task.CompletedTask;
        }

        public Task DeleteIfExistsAsync(string listId, string id, CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();
            _lists.Remove(id);
            _wishes.Remove((listId, id));
            _reservations.Remove((listId, id));
            return Task.CompletedTask;
        }

        public Task<IReadOnlyList<StoredWish>> ListAsync(string listId, CancellationToken cancellationToken) =>
            Task.FromResult<IReadOnlyList<StoredWish>>(
                _wishes.Values.Where(w => w.Wish.ListId == listId && w.Wish.Type == "wish").ToList());

        public Task<int> CountAsync(string listId, CancellationToken cancellationToken) =>
            Task.FromResult(_wishes.Values.Count(w => w.Wish.ListId == listId && w.Wish.Type == "wish"));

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
            var removed = _wishes.Remove((listId, wishId));
            _reservations.Remove((listId, "res:" + wishId));
            return Task.FromResult(removed);
        }

        private string NextETag() => $"\"p-{Interlocked.Increment(ref _version)}\"";
    }
}
