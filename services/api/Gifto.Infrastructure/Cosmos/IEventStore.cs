namespace Gifto.Infrastructure.Cosmos;

public sealed record EventDocument(
    string Id,
    string ListId,
    string Type,
    string OrganizerId,
    string Kind,
    string? BeneficiaryId,
    IReadOnlyList<string> ParticipantIds,
    DateOnly Date,
    long TargetTenThousandths,
    string Currency,
    DateTimeOffset CreatedAt,
    IReadOnlyDictionary<string, string>? ParticipantVersions = null,
    bool Yearly = false,
    IReadOnlyDictionary<string, IReadOnlyDictionary<string, string>>? Draws = null,
    EventPollHistory? PollHistory = null);

public sealed record EventPollHistory(
    IReadOnlyList<DateOnly> Options,
    IReadOnlyDictionary<string, IReadOnlyList<DateOnly>> Votes);

public sealed record StoredEvent(EventDocument Event, string ETag);

public interface IEventStore
{
    Task<StoredEvent> CreateAsync(EventDocument item, CancellationToken cancellationToken);
    Task<StoredEvent?> FindAsync(string id, CancellationToken cancellationToken);

    /// <summary>Discovery candidates only; re-read and authorize each item before returning it.</summary>
    Task<IReadOnlyList<string>> FindIdsByParticipantAsync(string userId, CancellationToken cancellationToken);

    /// <summary>Fences a response against a concurrent change or deletion.</summary>
    Task<bool> TryFenceAsync(StoredEvent item, CancellationToken cancellationToken);

    Task<bool> TryAssignDrawAsync(StoredEvent item, string occurrence, IReadOnlyDictionary<string, string> assignments,
        CancellationToken cancellationToken);
}
