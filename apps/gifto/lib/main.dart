import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/app.dart';
import 'package:gifto/core/config/firebase_config.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  if (firebaseAuthEmulatorHost.isNotEmpty) {
    final separator = firebaseAuthEmulatorHost.lastIndexOf(':');
    await FirebaseAuth.instance.useAuthEmulator(
      firebaseAuthEmulatorHost.substring(0, separator),
      int.parse(firebaseAuthEmulatorHost.substring(separator + 1)),
    );
  }
  runApp(const ProviderScope(child: GiftoApp()));
}
