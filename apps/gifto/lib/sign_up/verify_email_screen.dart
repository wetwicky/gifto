import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const verificationCheckInterval = Duration(seconds: 5);
const resendCooldown = Duration(seconds: 60);

/// Email verification screen (verifyEmailTitle; architecture §5.1 steps 4 and 5).
///
/// Checks every 5 s while visible and on resume. Once the email is verified,
/// creates the gifto profile with the age attestation and the versions the
/// person accepted, then opens home. If the versions changed meanwhile, the
/// person reads and accepts them again.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  bool _checking = false;
  bool _failed = false;
  Timer? _resendCooldown;
  bool _resendFailed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _start();
        unawaited(_check());
      },
      onHide: _stop,
    );
    _start();
  }

  @override
  void dispose() {
    _stop();
    _resendCooldown?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(verificationCheckInterval, (_) => _check());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _check() async {
    if (_checking) {
      return;
    }
    _checking = true;
    try {
      final auth = ref.read(authGatewayProvider);
      if (!await auth.reloadEmailVerified()) {
        return;
      }
      final draft = ref.read(signUpDraftProvider);
      final legal = draft.acceptedLegal;
      if (legal == null) {
        // Signed in earlier with an unverified email, so the draft is gone:
        // the legal acceptance is asked again, not the age.
        _stop();
        if (mounted) {
          context.go(AppRoutes.signUpFinish);
        }
        return;
      }
      final outcome = await ref
          .read(onboardingClientProvider)
          .submit(
            idToken: await auth.freshIdToken(),
            ageAttested14Plus: draft.ageAttested14Plus,
            termsVersion: legal.termsVersion,
            privacyVersion: legal.privacyVersion,
          );
      if (!mounted) {
        return;
      }
      switch (outcome) {
        case OnboardingOutcome.created || OnboardingOutcome.alreadyExists:
          _stop();
          ref.read(meProfileProvider.notifier).profileCreated();
          context.go('/');
        case OnboardingOutcome.legalOutdated:
          _stop();
          ref.read(signUpDraftProvider.notifier).legalOutdated();
          context.go(AppRoutes.signUpTerms);
        case OnboardingOutcome.emailUnverified:
          break;
        case OnboardingOutcome.unauthorized:
          _stop();
          await signOut(ref);
        case OnboardingOutcome.failed:
          setState(() => _failed = true);
      }
    } on Object {
      if (mounted) {
        setState(() => _failed = true);
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _resend() async {
    setState(() => _resendFailed = false);
    try {
      await ref.read(authGatewayProvider).resendVerificationEmail();
      if (mounted) {
        setState(() {
          _resendCooldown = Timer(resendCooldown, () {
            if (mounted) {
              setState(() => _resendCooldown = null);
            }
          });
        });
      }
    } on Object {
      if (mounted) {
        setState(() => _resendFailed = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    final draft = ref.watch(signUpDraftProvider);
    // Allowed through while the session was loading: signed out and without
    // the sign-up steps, this screen is not for this person.
    if (!draft.legalAccepted &&
        (session is AsyncData<SignedInUser?> && session.value == null ||
            session is AsyncError<SignedInUser?>)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go(
            draft.ageAttested14Plus
                ? AppRoutes.signUpTerms
                : AppRoutes.signUpAge,
          );
        }
      });
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.verifyEmailTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.verifyEmailBody),
          const SizedBox(height: 16),
          Text(l10n.verifyEmailSpamHint),
          if (_failed) ...[
            const SizedBox(height: 16),
            Text(
              l10n.onboardingFailed,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: _resendCooldown == null ? _resend : null,
            child: Text(l10n.resendVerification),
          ),
          if (_resendFailed) ...[
            const SizedBox(height: 16),
            Text(
              l10n.resendVerificationFailed,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(onPressed: () => signOut(ref), child: Text(l10n.signOut)),
        ],
      ),
    );
  }
}
