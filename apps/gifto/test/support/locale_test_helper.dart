import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pins the test platform locale to French for existing behaviour tests that
/// assert approved French copy.
void pinFrenchLocale(WidgetTester tester) {
  tester.platformDispatcher.localesTestValue = const [Locale('fr')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
}
