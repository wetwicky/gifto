import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/core/config/config_error_app.dart';
import 'package:gifto/core/config/firebase_config.dart';
import 'package:gifto/core/config/release_config_guard.dart';

const _apiKey = 'AIza00000000000000000000000000000000000';
const _appId = '1:123456789012:android:abcdef0123456789';
const _senderId = '123456789012';

String? check({
  required String projectId,
  required String authEmulatorHost,
  String apiKey = _apiKey,
  String appId = _appId,
  String messagingSenderId = _senderId,
  String apiUrl = 'https://api.gifto.test',
  String siteUrl = 'https://site.gifto.test',
}) => releaseConfigProblem(
  projectId: projectId,
  authEmulatorHost: authEmulatorHost,
  apiKey: apiKey,
  appId: appId,
  messagingSenderId: messagingSenderId,
  apiUrl: apiUrl,
  siteUrl: siteUrl,
);

String? start({
  required bool isRelease,
  required String projectId,
  required String authEmulatorHost,
}) => startupRefusal(
  isRelease: isRelease,
  projectId: projectId,
  authEmulatorHost: authEmulatorHost,
  apiKey: _apiKey,
  appId: _appId,
  messagingSenderId: _senderId,
  apiUrl: 'https://api.gifto.test',
  siteUrl: 'https://site.gifto.test',
);

void main() {
  group('the Firebase configuration defaults', () {
    test('no Auth emulator unless a dart-define names one', () {
      // `flutter test` passes no FIREBASE_AUTH_EMULATOR_HOST.
      expect(firebaseAuthEmulatorHost, isEmpty);
    });
  });

  group('releaseConfigProblem', () {
    test('a real project and no emulator is fine', () {
      expect(check(projectId: 'gifto-prod', authEmulatorHost: ''), isNull);
    });

    test('an emulator host is refused', () {
      final problem = check(
        projectId: 'gifto-prod',
        authEmulatorHost: 'localhost:9099',
      );

      expect(problem, isNotNull);
      expect(problem, contains('FIREBASE_AUTH_EMULATOR_HOST'));
    });

    test('a missing project id is refused', () {
      for (final projectId in ['', '   ']) {
        final problem = check(projectId: projectId, authEmulatorHost: '');

        expect(problem, isNotNull, reason: 'project id "$projectId"');
        expect(problem, contains('FIREBASE_PROJECT_ID'));
      }
    });

    test('a demo project is refused, whatever the case', () {
      for (final projectId in ['demo-gifto', 'demo-', 'Demo-gifto']) {
        final problem = check(projectId: projectId, authEmulatorHost: '');

        expect(problem, isNotNull, reason: 'project id "$projectId"');
        expect(problem, contains('FIREBASE_PROJECT_ID'));
      }
    });

    test('a project whose name only contains demo is fine', () {
      expect(check(projectId: 'gifto-demo', authEmulatorHost: ''), isNull);
    });

    test('missing or development Firebase client values are refused', () {
      for (final value in ['', '   ', 'demo-api-key']) {
        expect(
          check(projectId: 'gifto-prod', authEmulatorHost: '', apiKey: value),
          contains('FIREBASE_API_KEY'),
          reason: value,
        );
      }
      for (final value in ['', '   ', '1:000000000000:web:0000000000000000']) {
        expect(
          check(projectId: 'gifto-prod', authEmulatorHost: '', appId: value),
          contains('FIREBASE_APP_ID'),
          reason: value,
        );
      }
      for (final value in ['', '   ', '000000000000']) {
        expect(
          check(
            projectId: 'gifto-prod',
            authEmulatorHost: '',
            messagingSenderId: value,
          ),
          contains('FIREBASE_MESSAGING_SENDER_ID'),
          reason: value,
        );
      }
    });

    test('production app ids for every platform are fine', () {
      for (final platform in ['android', 'ios', 'web']) {
        expect(
          check(
            projectId: 'gifto-prod',
            authEmulatorHost: '',
            appId: '1:123456789012:$platform:abcdef0123456789',
          ),
          isNull,
        );
      }
    });

    test('an API or site URL that is not https or is local is refused', () {
      for (final value in [
        '',
        'api.gifto.test',
        'http://api.gifto.test',
        'https://',
        'not a url',
        'http://localhost:5080',
        'https://localhost:5080',
        'https://LOCALHOST',
        'https://127.0.0.1',
        'https://10.0.2.2',
        'https://[::1]',
        'https://gifto.local',
      ]) {
        expect(
          check(projectId: 'gifto-prod', authEmulatorHost: '', apiUrl: value),
          contains('API_BASE_URL'),
          reason: value,
        );
        expect(
          check(projectId: 'gifto-prod', authEmulatorHost: '', siteUrl: value),
          contains('SITE_BASE_URL'),
          reason: value,
        );
      }
    });

    test('every problem is reported', () {
      final problem = check(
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
        start(
          isRelease: false,
          projectId: 'demo-gifto',
          authEmulatorHost: 'localhost:9099',
        ),
        isNull,
      );
    });

    test('a release build with the demo defaults refuses', () {
      expect(
        start(isRelease: true, projectId: 'demo-gifto', authEmulatorHost: ''),
        isNotNull,
      );
    });

    test('a correctly configured release build starts', () {
      expect(
        start(isRelease: true, projectId: 'gifto-prod', authEmulatorHost: ''),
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
