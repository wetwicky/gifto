namespace Gifto.Infrastructure.Cosmos;

public sealed record ReportDocument(
    string Id,
    string Type,
    string ReporterId,
    string SubjectType,
    string SubjectId,
    string Reason,
    string Status,
    DateTimeOffset CreatedAt);

public interface IReportStore
{
    Task CreateAsync(ReportDocument report, CancellationToken cancellationToken);

    Task<IReadOnlyList<ReportDocument>> ListByReporterAsync(string reporterId, CancellationToken cancellationToken);
}
