import 'package:material_ui/material_ui.dart';

/// Shown instead of the app when a release build is misconfigured. It touches
/// neither Firebase nor the router. It is for whoever built the release, not
/// for the people who use the app.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'This build is misconfigured and did not start.\n\n$message',
                key: const Key('configError'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
