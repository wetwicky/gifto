import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/bootstrap.dart';
import 'package:gifto/core/config/config_error_app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late int firebaseStarts;

  setUp(() => firebaseStarts = 0);

  Future<Widget> start({required bool isRelease}) => bootstrapApp(
    isRelease: isRelease,
    projectId: 'demo-gifto',
    authEmulatorHost: '',
    startFirebase: () async => firebaseStarts++,
  );

  testWidgets('a release build on the demo project shows the configuration '
      'error and never starts Firebase', (tester) async {
    await tester.pumpWidget(await start(isRelease: true));

    expect(find.byKey(const Key('configError')), findsOneWidget);
    expect(find.textContaining('FIREBASE_PROJECT_ID'), findsOneWidget);
    expect(firebaseStarts, 0);
  });

  testWidgets('a release build on a real project with the default client '
      'configuration refuses to start', (tester) async {
    await tester.pumpWidget(
      await bootstrapApp(
        isRelease: true,
        projectId: 'gifto-prod',
        authEmulatorHost: '',
        startFirebase: () async => fail('Firebase must not start.'),
      ),
    );

    expect(find.byKey(const Key('configError')), findsOneWidget);
    expect(find.textContaining('FIREBASE_API_KEY'), findsOneWidget);
    expect(find.textContaining('API_BASE_URL'), findsOneWidget);
  });

  test(
    'a debug build on the demo project starts Firebase, then the app',
    () async {
      final app = await start(isRelease: false);

      expect(firebaseStarts, 1);
      expect(app, isNot(isA<ConfigErrorApp>()));
    },
  );
}
