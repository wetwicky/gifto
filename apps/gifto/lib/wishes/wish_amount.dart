/// Prices use ten-thousandths, independently of ISO currency minor units.
/// The maximum is 99,999,999.9999. No floating-point arithmetic is used.
class WishPrice {
  const WishPrice(this.tenThousandths, this.currency);

  final int tenThousandths;
  final String currency;

  @override
  bool operator ==(Object other) =>
      other is WishPrice &&
      other.tenThousandths == tenThousandths &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(tenThousandths, currency);
}

int? parseWishAmount(String input) {
  final match = RegExp(r'^(\d{1,8})(?:[.,](\d{1,4}))?$')
      .firstMatch(input.trim());
  if (match == null) return null;
  final whole = int.parse(match[1]!);
  final fraction = (match[2] ?? '').padRight(4, '0');
  return whole * 10000 + int.parse(fraction);
}

String formatWishAmount(int units, {required bool french}) {
  final whole = units ~/ 10000;
  final fraction = units % 10000;
  return fraction == 0
      ? '$whole'
      : '$whole${french ? ',' : '.'}${fraction.toString().padLeft(4, '0').replaceFirst(RegExp(r'0+$'), '')}';
}
