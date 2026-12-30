import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/me_client.dart';

/// What home knows about the signed-in person's profile.
sealed class MeState {
  const MeState();
}

final class MeReady extends MeState {
  const MeReady(this.profile);

  final MeProfile profile;
}

/// No active profile. [redirect] is false when home already sent the person to
/// finish their sign-up once and got the same answer again.
final class MeOnboardingRequired extends MeState {
  const MeOnboardingRequired({required this.redirect});

  final bool redirect;
}

final class MeUnavailable extends MeState {
  const MeUnavailable();
}

final class MeSignedOut extends MeState {
  const MeSignedOut();
}

/// The in-memory cache of /v1/me for this session. It lives
/// in the SessionScope, so signing out drops it.
final meProfileProvider = AsyncNotifierProvider<MeProfileController, MeState>(
  MeProfileController.new,
);

class MeProfileController extends AsyncNotifier<MeState> {
  bool _sentToFinishSignUp = false;
  MeReady? _lastReady;

  @override
  Future<MeState> build() {
    ref.listen(offlineStatusProvider, (_, next) {
      if (next == OfflineStatus.offline &&
          state.value is MeUnavailable &&
          _lastReady != null) {
        state = AsyncData(_lastReady!);
      }
    });
    return _load();
  }

  MeState _unavailable() =>
      ref.read(offlineStatusProvider) == OfflineStatus.offline &&
          _lastReady != null
      ? _lastReady!
      : const MeUnavailable();

  Future<MeState> _load() async {
    final auth = ref.read(authGatewayProvider);
    final MeLoadOutcome outcome;
    try {
      final token = await auth.freshIdToken();
      if (!ref.mounted) return const MeUnavailable();
      outcome = await ref.read(meClientProvider).get(token);
    } on Object {
      if (!ref.mounted) return const MeUnavailable();
      return _unavailable();
    }
    if (!ref.mounted) return const MeUnavailable();
    switch (outcome) {
      case MeLoaded(:final profile):
        _sentToFinishSignUp = false;
        return _lastReady = MeReady(profile);
      case MeLoadOnboardingRequired():
        _lastReady = null;
        final redirect = !_sentToFinishSignUp;
        _sentToFinishSignUp = true;
        return MeOnboardingRequired(redirect: redirect);
      case MeLoadUnauthorized():
        _lastReady = null;
        return const MeSignedOut();
      case MeLoadFailed():
        return _unavailable();
    }
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    final loaded = await _load();
    if (ref.mounted) state = AsyncData(loaded);
  }

  /// Keeps the profile returned by a successful save.
  void saved(MeProfile profile) {
    _sentToFinishSignUp = false;
    _lastReady = MeReady(profile);
    state = AsyncData(_lastReady!);
  }

  /// Called when onboarding succeeds, so home reads the new profile.
  void profileCreated() {
    _lastReady = null;
    ref.invalidateSelf();
  }
}
