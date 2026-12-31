using System.Security.Cryptography;

namespace Gifto.Domain;

public static class ExchangeDraw
{
    public const int MaxConstrainedParticipants = 128;
    public const int MaxExclusions = 4096;

    public static bool IsValid(IReadOnlyList<string> participants, IReadOnlyDictionary<string, string> assignments) =>
        participants.Count >= 2 &&
        participants.All(id => !string.IsNullOrWhiteSpace(id)) &&
        participants.Distinct(StringComparer.Ordinal).Count() == participants.Count &&
        assignments.Count == participants.Count &&
        participants.All(id => assignments.TryGetValue(id, out var recipient) && recipient != id &&
            participants.Contains(recipient, StringComparer.Ordinal)) &&
        assignments.Values.Distinct(StringComparer.Ordinal).Count() == participants.Count;

    public static IReadOnlyDictionary<string, string>? Create(IReadOnlyList<string> participants)
    {
        if (participants.Count < 2 || participants.Any(string.IsNullOrWhiteSpace) ||
            participants.Distinct(StringComparer.Ordinal).Count() != participants.Count)
            return null;

        for (var attempt = 0; attempt < 128; attempt++)
        {
            var recipients = participants.ToArray();
            for (var i = recipients.Length - 1; i > 0; i--)
            {
                var j = RandomNumberGenerator.GetInt32(i + 1);
                (recipients[i], recipients[j]) = (recipients[j], recipients[i]);
            }
            if (recipients.Where((recipient, i) => recipient == participants[i]).Any()) continue;
            return participants.Select((giver, i) => (giver, recipient: recipients[i]))
                .ToDictionary(pair => pair.giver, pair => pair.recipient, StringComparer.Ordinal);
        }
        return null;
    }

    public static bool ValidExclusions(IReadOnlyList<string> participants, IReadOnlyList<DrawExclusion>? exclusions)
    {
        if (participants.Count is < 2 or > MaxConstrainedParticipants ||
            participants.Any(string.IsNullOrWhiteSpace) ||
            participants.Distinct(StringComparer.Ordinal).Count() != participants.Count ||
            exclusions is null || exclusions.Count > MaxExclusions)
            return false;
        var ids = participants.ToHashSet(StringComparer.Ordinal);
        return exclusions.All(pair => pair is not null &&
            !string.IsNullOrWhiteSpace(pair.GiverId) && !string.IsNullOrWhiteSpace(pair.RecipientId) &&
            pair.GiverId != pair.RecipientId && ids.Contains(pair.GiverId) && ids.Contains(pair.RecipientId));
    }

    public static IReadOnlyDictionary<string, string>? CreateExcluding(
        IReadOnlyList<string> participants, IReadOnlyList<DrawExclusion>? exclusions)
    {
        if (!ValidExclusions(participants, exclusions)) return null;
        var blocked = exclusions!.Select(pair => (pair.GiverId, pair.RecipientId)).ToHashSet();
        var candidates = new Dictionary<string, string[]>(StringComparer.Ordinal);
        foreach (var giver in participants)
        {
            var choices = participants.Where(recipient => recipient != giver && !blocked.Contains((giver, recipient))).ToArray();
            Shuffle(choices);
            candidates.Add(giver, choices);
        }
        var givers = participants.ToArray();
        Shuffle(givers);
        var recipientToGiver = new Dictionary<string, string>(StringComparer.Ordinal);
        foreach (var giver in givers)
            if (!Assign(giver, new HashSet<string>(StringComparer.Ordinal))) return null;
        return recipientToGiver.ToDictionary(pair => pair.Value, pair => pair.Key, StringComparer.Ordinal);

        bool Assign(string giver, HashSet<string> visited)
        {
            foreach (var recipient in candidates[giver])
            {
                if (!visited.Add(recipient)) continue;
                if (!recipientToGiver.TryGetValue(recipient, out var previous) || Assign(previous, visited))
                {
                    recipientToGiver[recipient] = giver;
                    return true;
                }
            }
            return false;
        }
    }

    private static void Shuffle(string[] values)
    {
        for (var i = values.Length - 1; i > 0; i--)
        {
            var j = RandomNumberGenerator.GetInt32(i + 1);
            (values[i], values[j]) = (values[j], values[i]);
        }
    }
}

public sealed record DrawExclusion(string GiverId, string RecipientId);
