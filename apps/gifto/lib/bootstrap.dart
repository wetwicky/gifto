import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/app.dart';
import 'package:gifto/core/config/config_error_app.dart';
import 'package:gifto/core/config/release_config_guard.dart';
import 'package:material_ui/material_ui.dart';

/// What the app starts as: the configuration error for a misconfigured
/// release build, before Firebase and before the app; otherwise the app, once
/// Firebase is started.
Future<Widget> bootstrapApp({
  required bool isRelease,
  required String projectId,
  required String authEmulatorHost,
  required Future<void> Function() startFirebase,
}) async {
  final refusal = startupRefusal(
    isRelease: isRelease,
    projectId: projectId,
    authEmulatorHost: authEmulatorHost,
  );
  if (refusal != null) {
    return ConfigErrorApp(message: refusal);
  }
  await startFirebase();
  return const ProviderScope(child: GiftoApp());
}
