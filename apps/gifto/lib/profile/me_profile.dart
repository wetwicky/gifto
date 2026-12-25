import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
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
/// finish their sign-up once and got the same answer again (design §5.4).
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

/// The in-memory cache of /v1/me for this session (US-GFT-39 rules). It lives
/// in the SessionScope, so signing out drops it.
final meProfileProvider = AsyncNotifierProvider<MeProfileController, MeState>(
  MeProfileController.new,
);

class MeProfileController extends AsyncNotifier<MeState> {
  bool _sentToFinishSignUp = false;

  @override
  Future<MeState> build() => _load();

  Future<MeState> _load() async {
    final auth = ref.read(authGatewayProvider);
    final MeLoadOutcome outcome;
    try {
      outcome = await ref.read(meClientProvider).get(await auth.freshIdToken());
    } on Object {
      return const MeUnavailable();
    }
    switch (outcome) {
      case MeLoaded(:final profile):
        _sentToFinishSignUp = false;
        return MeReady(profile);
      case MeLoadOnboardingRequired():
        final redirect = !_sentToFinishSignUp;
        _sentToFinishSignUp = true;
        return MeOnboardingRequired(redirect: redirect);
      case MeLoadUnauthorized():
        return const MeSignedOut();
      case MeLoadFailed():
        return const MeUnavailable();
    }
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = AsyncData(await _load());
  }

  /// Keeps the profile returned by a successful save.
  void saved(MeProfile profile) {
    _sentToFinishSignUp = false;
    state = AsyncData(MeReady(profile));
  }

  /// Called when onboarding succeeds, so home reads the new profile.
  void profileCreated() {
    ref.invalidateSelf();
  }
}
