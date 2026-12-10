/// Why a release build must not start with this Firebase configuration, or
/// null when it is fine. Mirrors the API guard on unsigned tokens (ADR 0004):
/// a release build must never reach an Auth emulator or a `demo-` project.
String? releaseConfigProblem({
  required String projectId,
  required String authEmulatorHost,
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
  ];
  return problems.isEmpty ? null : problems.join('\n');
}

/// The message to show instead of the app, or null to start it. Only a
/// release build is checked: debug and profile builds run against the emulator.
String? startupRefusal({
  required bool isRelease,
  required String projectId,
  required String authEmulatorHost,
}) => isRelease
    ? releaseConfigProblem(
        projectId: projectId,
        authEmulatorHost: authEmulatorHost,
      )
    : null;
