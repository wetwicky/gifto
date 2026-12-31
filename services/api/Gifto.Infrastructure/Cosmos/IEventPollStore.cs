namespace Gifto.Infrastructure.Cosmos;

public sealed record EventPollDocument(
    string Id,
    string ListId,
    string Type,
    string OrganizerId,
    IReadOnlyList<string> ParticipantIds,
    IReadOnlyDictionary<string, string> ParticipantVersions,
    IReadOnlyList<DateOnly> Options,
    IReadOnlyDictionary<string, IReadOnlyList<DateOnly>> Votes,
    long TargetTenThousandths,
    string Currency,
    DateTimeOffset CreatedAt);

public sealed record StoredEventPoll(EventPollDocument Poll, string ETag);

public interface IEventPollStore
{
    Task<StoredEventPoll> CreateAsync(EventPollDocument poll, CancellationToken cancellationToken);
    Task<StoredEventPoll?> FindAsync(string id, CancellationToken cancellationToken);
    Task<IReadOnlyList<string>> FindIdsByParticipantAsync(string userId, CancellationToken cancellationToken);
    Task<bool> TryReplaceAsync(StoredEventPoll current, EventPollDocument updated, CancellationToken cancellationToken);
    Task<bool> TryFinalizeAsync(StoredEventPoll current, EventDocument result, CancellationToken cancellationToken);
}
