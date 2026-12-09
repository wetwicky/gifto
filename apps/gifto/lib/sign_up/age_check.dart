const _minimumAgeInMonths = 14 * 12;

/// Whether someone born in [birthMonth] of [birthYear] is 14 or over [today].
///
/// The day of birth isn't asked: a person born in the same month 14 years ago
/// counts as 14 (ADR 0005).
bool isFourteenOrOver({
  required int birthYear,
  required int birthMonth,
  required DateTime today,
}) {
  final months = (today.year - birthYear) * 12 + (today.month - birthMonth);
  return months >= _minimumAgeInMonths;
}
