using System.Collections.Immutable;

namespace Gifto.Domain;

public enum GiftEventKind { Birthday, Exchange }

public sealed class GiftEvent
{
    private GiftEvent(UserId organizer, GiftEventKind kind, UserId? beneficiary,
        ImmutableHashSet<UserId> participants, DateOnly date, WishAmount target)
    {
        Organizer = organizer;
        Kind = kind;
        Beneficiary = beneficiary;
        Participants = participants;
        Date = date;
        Target = target;
    }

    public UserId Organizer { get; }
    public GiftEventKind Kind { get; }
    public UserId? Beneficiary { get; }
    public ImmutableHashSet<UserId> Participants { get; }
    public DateOnly Date { get; }
    public WishAmount Target { get; }

    public static DateOnly? NextYearlyOccurrence(DateOnly anniversary, DateOnly today)
    {
        if (today <= anniversary) return anniversary;
        var year = today.Year;
        var day = Math.Min(anniversary.Day, DateTime.DaysInMonth(year, anniversary.Month));
        var occurrence = new DateOnly(year, anniversary.Month, day);
        if (occurrence >= today) return occurrence;
        if (year == 9999) return null;
        year++;
        day = Math.Min(anniversary.Day, DateTime.DaysInMonth(year, anniversary.Month));
        return new DateOnly(year, anniversary.Month, day);
    }

    public static GiftEvent? Create(UserId organizer, GiftEventKind kind, UserId? beneficiary,
        IEnumerable<UserId> participants, DateOnly date, long targetTenThousandths,
        string? chosenCurrency, string? defaultCurrency)
    {
        if (string.IsNullOrWhiteSpace(organizer.Value) ||
            !Enum.IsDefined(kind) ||
            targetTenThousandths is < 0 or > WishAmount.MaxTenThousandths)
            return null;

        var currency = chosenCurrency ?? defaultCurrency;
        if (!CurrencyCodes.IsSupported(currency)) return null;

        var people = participants.ToImmutableHashSet().Add(organizer);
        if (people.Any(person => string.IsNullOrWhiteSpace(person.Value))) return null;
        if (kind == GiftEventKind.Birthday &&
            (beneficiary is null || string.IsNullOrWhiteSpace(beneficiary.Value.Value) ||
             !people.Contains(beneficiary.Value))) return null;
        if (kind == GiftEventKind.Exchange && beneficiary is not null) return null;

        return new GiftEvent(organizer, kind, beneficiary, people, date,
            new WishAmount(targetTenThousandths, currency!));
    }
}
