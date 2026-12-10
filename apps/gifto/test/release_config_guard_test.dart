import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/core/config/config_error_app.dart';
import 'package:gifto/core/config/firebase_config.dart';
import 'package:gifto/core/config/release_config_guard.dart';

void main() {
  group('the Firebase configuration defaults', () {
    test('no Auth emulator unless a dart-define names one', () {
      // `flutter test` passes no FIREBASE_AUTH_EMULATOR_HOST.
      expect(firebaseAuthEmulatorHost, isEmpty);
    });
  });

  group('releaseConfigProblem', () {
    test('a real project and no emulator is fine', () {
      expect(
        releaseConfigProblem(projectId: 'gifto-prod', authEmulatorHost: ''),
        isNull,
      );
    });

    test('an emulator host is refused', () {
      final problem = releaseConfigProblem(
        projectId: 'gifto-prod',
        authEmulatorHost: 'localhost:9099',
      );

      expect(problem, isNotNull);
      expect(problem, contains('FIREBASE_AUTH_EMULATOR_HOST'));
    });

    test('a missing project id is refused', () {
      for (final projectId in ['', '   ']) {
        final problem = releaseConfigProblem(
          projectId: projectId,
          authEmulatorHost: '',
        );

        expect(problem, isNotNull, reason: 'project id "$projectId"');
        expect(problem, contains('FIREBASE_PROJECT_ID'));
      }
    });

    test('a demo project is refused, whatever the case', () {
      for (final projectId in ['demo-gifto', 'demo-', 'Demo-gifto']) {
        final problem = releaseConfigProblem(
          projectId: projectId,
          authEmulatorHost: '',
        );

        expect(problem, isNotNull, reason: 'project id "$projectId"');
        expect(problem, contains('FIREBASE_PROJECT_ID'));
      }
    });

    test('a project whose name only contains demo is fine', () {
      expect(
        releaseConfigProblem(projectId: 'gifto-demo', authEmulatorHost: ''),
        isNull,
      );
    });

    test('every problem is reported', () {
      final problem = releaseConfigProblem(
        projectId: 'demo-gifto',
        authEmulatorHost: '10.0.2.2:9099',
      );

      expect(problem, contains('FIREBASE_AUTH_EMULATOR_HOST'));
      expect(problem, contains('FIREBASE_PROJECT_ID'));
    });
  });

  group('the release start-up decision', () {
    test('a debug or profile build never refuses', () {
      expect(
        startupRefusal(
          isRelease: false,
          projectId: 'demo-gifto',
          authEmulatorHost: 'localhost:9099',
        ),
        isNull,
      );
    });

    test('a release build with the demo defaults refuses', () {
      expect(
        startupRefusal(
          isRelease: true,
          projectId: 'demo-gifto',
          authEmulatorHost: '',
        ),
        isNotNull,
      );
    });

    test('a correctly configured release build starts', () {
      expect(
        startupRefusal(
          isRelease: true,
          projectId: 'gifto-prod',
          authEmulatorHost: '',
        ),
        isNull,
      );
    });
  });

  testWidgets('the refusal is shown as plain text, with no app behind it', (
    tester,
  ) async {
    await tester.pumpWidget(const ConfigErrorApp(message: 'FIREBASE_X'));

    expect(find.textContaining('did not start'), findsOneWidget);
    expect(find.textContaining('FIREBASE_X'), findsOneWidget);
  });
}
