using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosSharedPurchaseStore(CosmosOptions options) : ISharedPurchaseStore, IDisposable
{
    private readonly SemaphoreSlim _createLock = new(1, 1);
    private Container? _container;
    private readonly Lazy<CosmosClient> _client = new(() => new CosmosClient(
        options.Endpoint,
        options.Key,
        new CosmosClientOptions
        {
            ConnectionMode = ConnectionMode.Gateway,
            LimitToEndpoint = true,
            UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
        }));

    public async Task<StoredPurchaseReservation?> FindReservationAsync(
        string listId, string wishId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReadItemAsync<ReservationDocument>(
                "res:" + wishId, new PartitionKey(listId), cancellationToken: cancellationToken);
            return new StoredPurchaseReservation(response.Resource, response.ETag);
        }
        catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }
    }

    public async Task<StoredPurchase?> FindAsync(string listId, string purchaseId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            var response = await container.ReadItemAsync<SharedPurchaseDocument>(
                purchaseId, new PartitionKey(listId), cancellationToken: cancellationToken);
            return new StoredPurchase(response.Resource, response.ETag);
        }
        catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }
    }

    public async Task<IReadOnlyList<SharedPurchaseDocument>> FindForUserAsync(
        string userId, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        var query = new QueryDefinition(
            "SELECT * FROM c WHERE c.type = 'sharedPurchase' AND " +
            "(c.reserverId = @userId OR ARRAY_CONTAINS(c.participants, { \"userId\": @userId }, true))")
            .WithParameter("@userId", userId);
        using var iterator = container.GetItemQueryIterator<SharedPurchaseDocument>(query);
        var purchases = new List<SharedPurchaseDocument>();
        while (iterator.HasMoreResults)
        {
            purchases.AddRange(await iterator.ReadNextAsync(cancellationToken));
        }
        return purchases;
    }

    public async Task<bool> TryCreateAsync(StoredList list, StoredWish wish, StoredPurchaseReservation reservation,
        SharedPurchaseDocument purchase, CancellationToken cancellationToken)
    {
        var r = reservation.Reservation;
        if (list.List.Type != "list" || list.List.Status != "active" ||
            list.List.Id != purchase.ListId || list.List.OwnerId != purchase.ListOwnerId ||
            wish.Wish.Type != "wish" || wish.Wish.ListId != purchase.ListId || wish.Wish.Id != purchase.WishId ||
            r.Type != "reservation" || r.ListId != purchase.ListId || r.WishId != purchase.WishId ||
            r.Id != "res:" + purchase.WishId || r.ReserverId != purchase.ReserverId || r.PurchaseId is not null ||
            purchase.ReserverId == purchase.ListOwnerId || purchase.Settled ||
            purchase.Participants.Count != 0 || purchase.Type != "sharedPurchase")
            return false;

        var container = await ContainerAsync(cancellationToken);
        using var result = await container.CreateTransactionalBatch(new PartitionKey(purchase.ListId))
            .ReplaceItem(list.List.Id, list.List, new TransactionalBatchItemRequestOptions { IfMatchEtag = list.ETag })
            .ReplaceItem(wish.Wish.Id, wish.Wish, new TransactionalBatchItemRequestOptions { IfMatchEtag = wish.ETag })
            .ReplaceItem(r.Id, r with { PurchaseId = purchase.Id },
                new TransactionalBatchItemRequestOptions { IfMatchEtag = reservation.ETag })
            .CreateItem(purchase)
            .ExecuteAsync(cancellationToken);
        return BatchResult(result);
    }

    public async Task<bool> TryReplaceAsync(StoredList list, StoredPurchaseReservation reservation, StoredPurchase current,
        SharedPurchaseDocument updated, CancellationToken cancellationToken)
    {
        var r = reservation.Reservation;
        var p = current.Purchase;
        if (list.List.Type != "list" || list.List.Status != "active" ||
            list.List.Id != p.ListId || list.List.OwnerId != p.ListOwnerId || r.Type != "reservation" ||
            r.ListId != p.ListId || r.WishId != p.WishId || r.ReserverId != p.ReserverId ||
            r.Id != "res:" + p.WishId || r.PurchaseId != p.Id || updated.Id != p.Id || updated.ListId != p.ListId ||
            updated.WishId != p.WishId || updated.ReserverId != p.ReserverId ||
            updated.ListOwnerId != p.ListOwnerId || updated.Currency != p.Currency ||
            updated.Type != p.Type || updated.CreatedAt != p.CreatedAt || updated.Settled != p.Settled || p.Settled)
            return false;

        var container = await ContainerAsync(cancellationToken);
        using var result = await container.CreateTransactionalBatch(new PartitionKey(p.ListId))
            .ReplaceItem(list.List.Id, list.List, new TransactionalBatchItemRequestOptions { IfMatchEtag = list.ETag })
            .ReplaceItem(r.Id, r, new TransactionalBatchItemRequestOptions { IfMatchEtag = reservation.ETag })
            .ReplaceItem(p.Id, updated, new TransactionalBatchItemRequestOptions { IfMatchEtag = current.ETag })
            .ExecuteAsync(cancellationToken);
        return BatchResult(result);
    }

    public async Task<bool> TryFenceAsync(StoredPurchase current, CancellationToken cancellationToken)
    {
        var container = await ContainerAsync(cancellationToken);
        try
        {
            await container.ReplaceItemAsync(current.Purchase, current.Purchase.Id,
                new PartitionKey(current.Purchase.ListId),
                new ItemRequestOptions { IfMatchEtag = current.ETag }, cancellationToken);
            return true;
        }
        catch (CosmosException ex) when (ex.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.PreconditionFailed)
        {
            return false;
        }
    }

    public async Task<bool> TryFenceActiveAsync(StoredList list, StoredPurchaseReservation reservation,
        StoredPurchase current, CancellationToken cancellationToken)
    {
        var r = reservation.Reservation;
        var p = current.Purchase;
        if (list.List.Type != "list" || list.List.Status != "active" ||
            list.List.Id != p.ListId || list.List.OwnerId != p.ListOwnerId || r.Type != "reservation" ||
            r.ListId != p.ListId || r.WishId != p.WishId || r.ReserverId != p.ReserverId ||
            r.Id != "res:" + p.WishId || r.PurchaseId != p.Id || p.Type != "sharedPurchase")
            return false;

        var container = await ContainerAsync(cancellationToken);
        using var result = await container.CreateTransactionalBatch(new PartitionKey(p.ListId))
            .ReplaceItem(list.List.Id, list.List, new TransactionalBatchItemRequestOptions { IfMatchEtag = list.ETag })
            .ReplaceItem(r.Id, r, new TransactionalBatchItemRequestOptions { IfMatchEtag = reservation.ETag })
            .ReplaceItem(p.Id, p, new TransactionalBatchItemRequestOptions { IfMatchEtag = current.ETag })
            .ExecuteAsync(cancellationToken);
        return BatchResult(result);
    }

    private static bool BatchResult(TransactionalBatchResponse result)
    {
        if (result.IsSuccessStatusCode) return true;
        if (result.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.PreconditionFailed or HttpStatusCode.Conflict)
            return false;
        throw new InvalidOperationException($"Shared purchase batch failed with HTTP {(int)result.StatusCode}.");
    }

    private async Task<Container> ContainerAsync(CancellationToken cancellationToken)
    {
        if (_container is not null) return _container;
        if (!options.CreateIfMissing) return _container = _client.Value.GetContainer(options.Database, "lists");
        await _createLock.WaitAsync(cancellationToken);
        try
        {
            if (_container is null)
            {
                Database database = await _client.Value.CreateDatabaseIfNotExistsAsync(
                    options.Database, cancellationToken: cancellationToken);
                _container = await database.CreateContainerIfNotExistsAsync(
                    new ContainerProperties("lists", "/listId"), cancellationToken: cancellationToken);
            }
            return _container;
        }
        finally
        {
            _createLock.Release();
        }
    }

    public void Dispose()
    {
        if (_client.IsValueCreated) _client.Value.Dispose();
        _createLock.Dispose();
    }
}
