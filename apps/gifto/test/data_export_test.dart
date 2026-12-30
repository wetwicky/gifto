import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/data_export.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/profile/profile_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'client sends the bearer token and keeps the original JSON bytes',
    () async {
      final bytes = utf8.encode('{"formatVersion":1,"name":"Éloïse"}');
      final client = ApiDataExportClient(
        'https://api.example.test/',
        MockClient((request) async {
          expect(request.url.path, '/v1/me/export');
          expect(request.headers['authorization'], 'Bearer token');
          return http.Response.bytes(bytes, 200);
        }),
      );
      expect(await client.fetch('token'), bytes);
    },
  );

  test('client refuses error responses and invalid export documents', () async {
    for (final response in [
      http.Response('{"formatVersion":1}', 403),
      http.Response('{"formatVersion":2}', 200),
      http.Response('not json', 200),
    ]) {
      final client = ApiDataExportClient(
        'https://api.example.test',
        MockClient((_) async => response),
      );
      await expectLater(client.fetch('token'), throwsA(isA<Object>()));
    }
  });

  testWidgets('exports only once and sends the JSON to the saver', (
    tester,
  ) async {
    final auth = _Auth();
    final client = _Client();
    final saver = _Saver();
    await _pump(tester, auth, client, saver);
    await tester.tap(find.byKey(const Key('exportData')));
    await tester.pumpAndSettle();
    expect(client.tokens, hasLength(1));
    expect(saver.saved, [client.data]);
    expect(
      find.text(
        'Could not export your data. Check your account and connection, then try again.',
      ),
      findsNothing,
    );
  });

  testWidgets('does not expose a late export after the account changes', (
    tester,
  ) async {
    final auth = _Auth();
    final client = _Client()..pending = Completer<Uint8List>();
    final saver = _Saver();
    await _pump(tester, auth, client, saver);
    await tester.tap(find.byKey(const Key('exportData')));
    await tester.pump();
    auth.subject = 'another-user';
    client.pending!.complete(client.data);
    await tester.pumpAndSettle();
    expect(saver.saved, isEmpty);
    expect(
      find.text(
        'Could not export your data. Check your account and connection, then try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('does not share when signed out before the request completes', (
    tester,
  ) async {
    final auth = _Auth();
    final client = _Client()..pending = Completer<Uint8List>();
    final saver = _Saver();
    await _pump(tester, auth, client, saver);
    await tester.tap(find.byKey(const Key('exportData')));
    await tester.pump();
    auth.subject = null;
    client.pending!.complete(client.data);
    await tester.pumpAndSettle();
    expect(saver.saved, isEmpty);
  });

  testWidgets(
    'does not share if the account changes while preparing the file',
    (tester) async {
      final auth = _Auth();
      final saver = _Saver()..beforeShare = () => auth.subject = 'another-user';
      await _pump(tester, auth, _Client(), saver);
      await tester.tap(find.byKey(const Key('exportData')));
      await tester.pumpAndSettle();
      expect(saver.saved, isEmpty);
    },
  );

  testWidgets('export is disabled offline', (tester) async {
    final client = _Client();
    await _pump(tester, _Auth(), client, _Saver(), offline: true);
    expect(
      tester.widget<TextButton>(find.byKey(const Key('exportData'))).onPressed,
      isNull,
    );
    expect(
      find.text('Connect to the internet to export your data.'),
      findsOneWidget,
    );
    expect(client.tokens, isEmpty);
  });

  testWidgets('profile remains usable on a small screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authGatewayProvider.overrideWithValue(_Auth()),
          signedInUserProvider.overrideWith(
            (ref) => Stream.value(const SignedInUser(email: 'a@example.com')),
          ),
          meProfileProvider.overrideWith(_Ready.new),
          offlineStatusProvider.overrideWith(() => _Status(false)),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('exportData')));
    expect(find.byKey(const Key('exportData')), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Auth auth,
  _Client client,
  _Saver saver, {
  bool offline = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authGatewayProvider.overrideWithValue(auth),
        dataExportClientProvider.overrideWithValue(client),
        dataExportSaverProvider.overrideWithValue(saver),
        meProfileProvider.overrideWith(_Ready.new),
        offlineStatusProvider.overrideWith(() => _Status(offline)),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: DataExportButton()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Auth implements AuthGateway {
  String? subject = 'user-a';

  @override
  Future<String> freshIdToken() async {
    final id = subject;
    if (id == null) throw StateError('Signed out');
    return 'header.${base64Url.encode(utf8.encode(jsonEncode({'sub': id})))}.signature';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Ready extends MeProfileController {
  @override
  Future<MeState> build() async => const MeReady(
    MeProfile(id: 'user-a', email: null, displayName: null, etag: '"v1"'),
  );
}

class _Status extends OfflineStatusController {
  _Status(this.offline);
  final bool offline;

  @override
  OfflineStatus build() =>
      offline ? OfflineStatus.offline : OfflineStatus.online;
}

class _Client implements DataExportClient {
  final data = Uint8List.fromList(utf8.encode('{"formatVersion":1}'));
  final tokens = <String>[];
  Completer<Uint8List>? pending;

  @override
  Future<Uint8List> fetch(String token) {
    tokens.add(token);
    return pending?.future ?? Future.value(data);
  }
}

class _Saver implements DataExportSaver {
  final saved = <Uint8List>[];
  void Function()? beforeShare;

  @override
  Future<void> save(
    Uint8List data,
    Rect origin,
    Future<bool> Function() isCurrent,
  ) async {
    beforeShare?.call();
    if (!await isCurrent()) throw StateError('Session changed');
    saved.add(data);
  }
}
