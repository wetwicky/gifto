namespace Gifto.Domain;

public static class DatePollPolicy
{
    public const int MaxOptions = 20;

    public static bool ValidOptions(IReadOnlyList<DateOnly>? options) =>
        options is { Count: >= 1 and <= MaxOptions } &&
        options.All(date => date != default) && options.Distinct().Count() == options.Count;

    public static bool ValidVote(IReadOnlyList<DateOnly>? options, IReadOnlyList<DateOnly>? votes) =>
        ValidOptions(options) && votes is not null &&
        votes.Count <= options!.Count && votes.Distinct().Count() == votes.Count &&
        votes.All(options.Contains);
}
