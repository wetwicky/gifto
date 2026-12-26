using System.Net;
using System.Text.Json;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api.Tests;

/// <summary>
/// US-GFT-38: unit tests for list hiding serialization, child-id query shape,
/// and transactional batch chunking / 404 fallback without needing the Cosmos emulator.
/// </summary>
public sealed class ListStoreCascadeTests
{
    private static readonly JsonSerializerOptions WebJson = new(JsonSerializerDefaults.Web);

    [Fact]
    public void ListDocument_WhenDeletingSinceIsNull_OmitsDeletingSinceFromJson()
    {
        var now = new DateTimeOffset(2026, 12, 26, 18, 0, 0, TimeSpan.Zero);
        var id = Guid.NewGuid().ToString("D");
        var active = new ListDocument(id, id, "list", "owner-1", "Noël", [], "active", now, now);

        var json = JsonSerializer.Serialize(active, WebJson);
        using var doc = JsonDocument.Parse(json);

        Assert.False(doc.RootElement.TryGetProperty("deletingSince", out _));
        Assert.Null(active.DeletingSince);
    }

    [Fact]
    public void ListDocument_WhenDeletingSinceIsSet_SerializesAsDeletingSince()
    {
        var created = new DateTimeOffset(2026, 12, 20, 14, 0, 0, TimeSpan.Zero);
        var deletingSince = new DateTimeOffset(2026, 12, 26, 18, 2, 41, 118, TimeSpan.Zero);
        var id = Guid.NewGuid().ToString("D");
        var hiding = new ListDocument(
            id,
            id,
            "list",
            "owner-1",
            "Noël",
            [],
            "deleting",
            created,
            created,
            deletingSince);

        var json = JsonSerializer.Serialize(hiding, WebJson);
        using var doc = JsonDocument.Parse(json);

        Assert.True(doc.RootElement.TryGetProperty("deletingSince", out var prop));
        Assert.Equal(deletingSince, prop.GetDateTimeOffset());

        var roundTripped = JsonSerializer.Deserialize<ListDocument>(json, WebJson);
        Assert.Equal(deletingSince, roundTripped?.DeletingSince);
    }

    [Fact]
    public void ChildIdsQuery_SelectsDocumentIdsExcludingTheListDocument()
    {
        Assert.Equal("SELECT VALUE c.id FROM c WHERE c.id != @listId", CosmosListStore.ChildIdsQuery);
    }

    [Fact]
    public async Task DeleteInBatches_EmptyIds_MakesNoCalls()
    {
        var batchCalls = 0;
        var singleCalls = 0;

        await CosmosListStore.DeleteInBatchesAsync(
            [],
            (_, _) =>
            {
                batchCalls++;
                return Task.FromResult(HttpStatusCode.OK);
            },
            (_, _) =>
            {
                singleCalls++;
                return Task.CompletedTask;
            },
            CancellationToken.None);

        Assert.Equal(0, batchCalls);
        Assert.Equal(0, singleCalls);
    }

    [Fact]
    public async Task DeleteInBatches_SplitsAt100IdsPerTransactionalBatch()
    {
        var ids = Enumerable.Range(1, 250).Select(i => $"id-{i}").ToList();
        var batchSizes = new List<int>();
        var singleCalls = 0;

        await CosmosListStore.DeleteInBatchesAsync(
            ids,
            (batch, _) =>
            {
                batchSizes.Add(batch.Count);
                return Task.FromResult(HttpStatusCode.OK);
            },
            (_, _) =>
            {
                singleCalls++;
                return Task.CompletedTask;
            },
            CancellationToken.None);

        Assert.Equal([100, 100, 50], batchSizes);
        Assert.Equal(0, singleCalls);
    }

    [Fact]
    public async Task DeleteInBatches_WhenABatchReturns404_FallsBackToSingleDeletesForThatBatchOnly()
    {
        var ids = Enumerable.Range(1, 105).Select(i => $"id-{i}").ToList();
        var batchAttempt = 0;
        var singleDeleted = new List<string>();

        await CosmosListStore.DeleteInBatchesAsync(
            ids,
            (_, _) =>
            {
                batchAttempt++;
                return Task.FromResult(batchAttempt == 1 ? HttpStatusCode.NotFound : HttpStatusCode.OK);
            },
            (id, _) =>
            {
                singleDeleted.Add(id);
                return Task.CompletedTask;
            },
            CancellationToken.None);

        Assert.Equal(2, batchAttempt);
        Assert.Equal(ids.Take(100), singleDeleted);
    }

    [Fact]
    public async Task DeleteInBatches_WhenABatchFailsWithNon404_Throws()
    {
        var ids = new[] { "id-1", "id-2" };

        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            CosmosListStore.DeleteInBatchesAsync(
                ids,
                (_, _) => Task.FromResult(HttpStatusCode.TooManyRequests),
                (_, _) => Task.CompletedTask,
                CancellationToken.None));
    }
}
