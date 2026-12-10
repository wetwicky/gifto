import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:gifto/bootstrap.dart';
import 'package:gifto/core/config/firebase_config.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    await bootstrapApp(
      isRelease: kReleaseMode,
      projectId: firebaseOptions.projectId,
      authEmulatorHost: firebaseAuthEmulatorHost,
      startFirebase: _startFirebase,
    ),
  );
}

Future<void> _startFirebase() async {
  await Firebase.initializeApp(options: firebaseOptions);
  if (firebaseAuthEmulatorHost.isNotEmpty) {
    final separator = firebaseAuthEmulatorHost.lastIndexOf(':');
    await FirebaseAuth.instance.useAuthEmulator(
      firebaseAuthEmulatorHost.substring(0, separator),
      int.parse(firebaseAuthEmulatorHost.substring(separator + 1)),
    );
  }
}
