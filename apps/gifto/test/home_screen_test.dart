import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/app.dart';

void main() {
  testWidgets('home screen shows the localized title', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: GiftoApp()));
    await tester.pumpAndSettle();

    expect(find.text('gifto'), findsOneWidget);
  });
}
