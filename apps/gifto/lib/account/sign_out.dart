import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:material_ui/material_ui.dart';

/// Ends the Firebase session, then starts the app over in a fresh
/// [SessionScope], so nothing the person loaded stays in memory for the next
/// person on the device (ADR 0003). The fresh router opens the start screen.
Future<void> signOut(WidgetRef ref) async {
  final auth = ref.read(authGatewayProvider);
  final startOver = ref.read(_startOverProvider);
  await auth.signOut();
  startOver();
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
  var _generation = 0;

  void _startOver(int generation) {
    if (mounted && generation == _generation) {
      setState(() => _generation++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final generation = _generation;
    void startOver() => _startOver(generation);
    return ProviderScope(
      key: ValueKey(generation),
      overrides: [
        ...widget.overrides,
        _startOverProvider.overrideWithValue(startOver),
        startedBySignOutProvider.overrideWithValue(generation > 0),
      ],
      child: _SessionGuard(onChange: startOver, child: widget.child),
    );
  }
}

class _SessionGuard extends ConsumerStatefulWidget {
  const _SessionGuard({required this.onChange, required this.child});
  final VoidCallback onChange;
  final Widget child;

  @override
  ConsumerState<_SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends ConsumerState<_SessionGuard> {
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _subscription;
  bool _resetting = false;

  @override
  void initState() {
    super.initState();
    _subscription = ref.listenManual(signedInUserProvider, (previous, next) {
      if (previous is AsyncData<SignedInUser?> &&
          previous.value != null &&
          (next is! AsyncData<SignedInUser?> ||
              !identical(previous.value, next.value)) &&
          !_resetting) {
        // Hide the old scope before replacing it after the current frame.
        _resetting = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onChange();
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(signedInUserProvider);
    return _resetting ? const SizedBox.shrink() : widget.child;
  }
}
