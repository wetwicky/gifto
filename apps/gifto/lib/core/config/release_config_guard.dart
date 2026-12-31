/// Why a release build must not start with this client configuration, or
/// null when it is fine. Mirrors the API guard on unsigned tokens (ADR 0004):
/// a release build must never reach an Auth emulator or a `demo-` project.
String? releaseConfigProblem({
  required String projectId,
  required String authEmulatorHost,
  required String apiKey,
  required String appId,
  required String messagingSenderId,
  required String apiUrl,
  required String siteUrl,
}) {
  final problems = <String>[
    if (authEmulatorHost.trim().isNotEmpty)
      'FIREBASE_AUTH_EMULATOR_HOST is set ("$authEmulatorHost"): '
          'a release build never uses the Auth emulator.',
    if (projectId.trim().isEmpty)
      'FIREBASE_PROJECT_ID is missing.'
    else if (projectId.trim().toLowerCase().startsWith('demo-'))
      'FIREBASE_PROJECT_ID is "$projectId": a demo- project only exists '
          'in the emulator.',
    if (!RegExp(r'^AIza[0-9A-Za-z_-]{35}$').hasMatch(apiKey))
      'FIREBASE_API_KEY is missing or is not a production Firebase API key.',
    if (!_isProductionAppId(appId))
      'FIREBASE_APP_ID is missing or is not a production Firebase app id.',
    if (!_isProductionSenderId(messagingSenderId))
      'FIREBASE_MESSAGING_SENDER_ID is missing or is not a production '
          'Firebase sender id.',
    if (!_isProductionUrl(apiUrl))
      'API_BASE_URL must be an https:// URL on a non-local host.',
    if (!_isProductionUrl(siteUrl))
      'SITE_BASE_URL must be an https:// URL on a non-local host.',
  ];
  return problems.isEmpty ? null : problems.join('\n');
}

bool _isProductionSenderId(String value) =>
    RegExp(r'^[0-9]+$').hasMatch(value) && value != '000000000000';

bool _isProductionAppId(String value) {
  final match = RegExp(r'^1:([0-9]+):(android|ios|web):[0-9a-f]+$')
      .firstMatch(value);
  return match != null && _isProductionSenderId(match.group(1)!);
}

bool _isProductionUrl(String value) {
  final uri = Uri.tryParse(value);
  if (!value.startsWith('https://') || uri == null || uri.host.isEmpty) {
    return false;
  }
  final host = uri.host.toLowerCase();
  final bare = host.endsWith('.') ? host.substring(0, host.length - 1) : host;
  final octets = bare.split('.');
  final isAndroidEmulator =
      octets.length == 4 &&
      octets[0] == '10' &&
      octets[1] == '0' &&
      octets[2] == '2' &&
      octets[3] == '2';
  return !(bare == 'localhost' ||
      bare.endsWith('.localhost') ||
      bare == '127.0.0.1' ||
      isAndroidEmulator ||
      bare == '::1' ||
      bare.endsWith('.local'));
}

/// The message to show instead of the app, or null to start it. Only a
/// release build is checked: debug and profile builds run against the emulator.
String? startupRefusal({
  required bool isRelease,
  required String projectId,
  required String authEmulatorHost,
  required String apiKey,
  required String appId,
  required String messagingSenderId,
  required String apiUrl,
  required String siteUrl,
}) => isRelease
    ? releaseConfigProblem(
        projectId: projectId,
        authEmulatorHost: authEmulatorHost,
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: messagingSenderId,
        apiUrl: apiUrl,
        siteUrl: siteUrl,
      )
    : null;
