/// Prices use hundredths, including for currencies with other customary scales.
/// The maximum is 9,999,999.99. No floating-point arithmetic is used.
class WishPrice {
  const WishPrice(this.minorUnits, this.currency);

  final int minorUnits;
  final String currency;

  @override
  bool operator ==(Object other) =>
      other is WishPrice &&
      other.minorUnits == minorUnits &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(minorUnits, currency);
}

int? parseWishAmount(String input) {
  final match = RegExp(r'^(\d{1,7})(?:[.,](\d{1,2}))?$')
      .firstMatch(input.trim());
  if (match == null) return null;
  final whole = int.parse(match[1]!);
  final fraction = (match[2] ?? '').padRight(2, '0');
  return whole * 100 + int.parse(fraction);
}

String formatWishAmount(int units, {required bool french}) {
  final whole = units ~/ 100;
  final fraction = units % 100;
  return fraction == 0
      ? '$whole'
      : '$whole${french ? ',' : '.'}${fraction.toString().padLeft(2, '0')}';
}
