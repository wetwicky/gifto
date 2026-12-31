using System.Security.Cryptography;

namespace Gifto.Domain;

public static class ExchangeDraw
{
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
}
