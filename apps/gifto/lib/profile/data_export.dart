import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'data_export_share_io.dart'
    if (dart.library.js_interop) 'data_export_share_web.dart';

abstract class DataExportClient {
  Future<Uint8List> fetch(String token);
}

final dataExportClientProvider = Provider<DataExportClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiDataExportClient(apiBaseUrl, client);
});

class ApiDataExportClient implements DataExportClient {
  ApiDataExportClient(this.baseUrl, this.client);

  final String baseUrl;
  final http.Client client;

  @override
  Future<Uint8List> fetch(String token) async {
    final apiClient = ApiClient(
      basePath: baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl,
      authentication: HttpBearerAuth()..accessToken = token,
    )..client = client;
    final response = await ProfileApi(apiClient)
        .exportMyDataWithHttpInfo()
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError('Export unavailable.');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic> || data['formatVersion'] != 1) {
      throw const FormatException('Unexpected export format.');
    }
    return response.bodyBytes;
  }
}

abstract class DataExportSaver {
  Future<void> save(
    Uint8List data,
    Rect origin,
    Future<bool> Function() isCurrent,
  );
}

final dataExportSaverProvider = Provider<DataExportSaver>(
  (ref) => PlatformDataExportSaver(),
);

class PlatformDataExportSaver implements DataExportSaver {
  @override
  Future<void> save(
    Uint8List data,
    Rect origin,
    Future<bool> Function() isCurrent,
  ) => shareExport(data, origin, isCurrent);
}

String? _subject(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    final sub = payload is Map<String, dynamic> ? payload['sub'] : null;
    return sub is String && sub.isNotEmpty ? sub : null;
  } on Object {
    return null;
  }
}

class DataExportButton extends ConsumerStatefulWidget {
  const DataExportButton({super.key});

  @override
  ConsumerState<DataExportButton> createState() => _DataExportButtonState();
}

class _DataExportButtonState extends ConsumerState<DataExportButton> {
  bool _loading = false;
  String? _error;

  Future<void> _export() async {
    final l10n = AppLocalizations.of(context);
    if (_loading || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = ref.read(authGatewayProvider);
      final token = await auth.freshIdToken();
      final subject = _subject(token);
      if (subject == null ||
          ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        throw StateError('Session or connection unavailable.');
      }
      final data = await ref.read(dataExportClientProvider).fetch(token);
      Future<bool> isCurrent() async {
        if (!mounted ||
            ref.read(offlineStatusProvider) == OfflineStatus.offline) {
          return false;
        }
        final current = await auth.freshIdToken();
        return mounted &&
            _subject(current) == subject &&
            ref.read(offlineStatusProvider) != OfflineStatus.offline;
      }

      if (!await isCurrent()) {
        throw StateError('Session or connection changed.');
      }
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      await ref
          .read(dataExportSaverProvider)
          .save(data, box.localToGlobal(Offset.zero) & box.size, isCurrent);
    } on Object {
      if (mounted) setState(() => _error = l10n.exportFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final ready = ref.watch(meProfileProvider).value is MeReady;
    return Column(
      children: [
        Text(l10n.exportPrivacy),
        TextButton(
          key: const Key('exportData'),
          onPressed: offline || !ready || _loading ? null : _export,
          child: Text(_loading ? l10n.exportWorking : l10n.exportAction),
        ),
        if (offline) Text(l10n.exportOffline),
        if (_error != null) Text(_error!),
      ],
    );
  }
}
