using System.Net;
using System.Text.Json;
using Microsoft.Azure.Cosmos;

namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosReservationStore(CosmosOptions options) : IReservationStore, IDisposable
{
    private readonly Lazy<CosmosClient> _client = new(() => new CosmosClient(
        options.Endpoint,
        options.Key,
        new CosmosClientOptions
        {
            ConnectionMode = ConnectionMode.Gateway,
            LimitToEndpoint = true,
            UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
        }));

    public async Task<ReservationCreateOutcome> TryCreateAsync(
        StoredList list,
        StoredWish wish,
        ReservationDocument reservation,
        CancellationToken cancellationToken)
    {
        var container = _client.Value.GetContainer(options.Database, "lists");
        using var result = await container.CreateTransactionalBatch(new PartitionKey(list.List.Id))
            .ReplaceItem(list.List.Id, list.List, new TransactionalBatchItemRequestOptions { IfMatchEtag = list.ETag })
            .ReplaceItem(wish.Wish.Id, wish.Wish, new TransactionalBatchItemRequestOptions { IfMatchEtag = wish.ETag })
            .CreateItem(reservation)
            .ExecuteAsync(cancellationToken);

        if (result.IsSuccessStatusCode)
        {
            return ReservationCreateOutcome.Created;
        }

        if (result.Count == 3 && result[2].StatusCode == HttpStatusCode.Conflict)
        {
            return ReservationCreateOutcome.AlreadyReserved;
        }

        if (result.StatusCode is HttpStatusCode.PreconditionFailed or HttpStatusCode.NotFound)
        {
            return ReservationCreateOutcome.Changed;
        }

        throw new InvalidOperationException($"Reservation batch failed with HTTP {(int)result.StatusCode}.");
    }

    public void Dispose()
    {
        if (_client.IsValueCreated)
        {
            _client.Value.Dispose();
        }
    }
}
