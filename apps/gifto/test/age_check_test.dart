import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/sign_up/age_check.dart';

void main() {
  final today = DateTime(2026, 12, 9);

  test('born in the same month 14 years ago counts as 14 or over', () {
    expect(
      isFourteenOrOver(birthYear: 2012, birthMonth: 12, today: today),
      isTrue,
    );
  });

  test('born one month too late is under 14', () {
    expect(
      isFourteenOrOver(birthYear: 2013, birthMonth: 1, today: today),
      isFalse,
    );
  });

  test('the threshold crosses a year boundary by month', () {
    final january = DateTime(2027, 1, 15);
    expect(
      isFourteenOrOver(birthYear: 2013, birthMonth: 1, today: january),
      isTrue,
    );
    expect(
      isFourteenOrOver(birthYear: 2013, birthMonth: 2, today: january),
      isFalse,
    );
  });

  test('a month later this year is under 14', () {
    expect(
      isFourteenOrOver(birthYear: 2026, birthMonth: 12, today: today),
      isFalse,
    );
  });

  test('no other minimum age: much older is accepted', () {
    expect(
      isFourteenOrOver(birthYear: 1906, birthMonth: 1, today: today),
      isTrue,
    );
  });
}
