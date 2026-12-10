import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:material_ui/material_ui.dart';

/// US-GFT-04: ends the Firebase session, then starts the app over in a fresh
/// [SessionScope], so nothing the person loaded stays in memory for the next
/// person on the device (ADR 0003). The fresh router opens the start screen.
Future<void> signOut(WidgetRef ref) async {
  await ref.read(authGatewayProvider).signOut();
  ref.read(_startOverProvider)();
}

/// Whether this scope began with a sign-out, so the router opens the start
/// screen rather than the page the app was first opened on.
final startedBySignOutProvider = Provider<bool>((ref) => false);

final _startOverProvider = Provider<void Function()>(
  (ref) => throw StateError('No SessionScope above the app.'),
);

/// The app's provider scope. Every provider's state, and so every in-memory
/// cache, lives in it and is dropped when the person signs out.
class SessionScope extends StatefulWidget {
  const SessionScope({
    required this.child,
    this.overrides = const [],
    super.key,
  });

  final Widget child;
  final List<Override> overrides;

  @override
  State<SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<SessionScope> {
  var _signOuts = 0;

  void _startOver() => setState(() => _signOuts++);

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      key: ValueKey(_signOuts),
      overrides: [
        ...widget.overrides,
        _startOverProvider.overrideWithValue(_startOver),
        startedBySignOutProvider.overrideWithValue(_signOuts > 0),
      ],
      child: widget.child,
    );
  }
}
