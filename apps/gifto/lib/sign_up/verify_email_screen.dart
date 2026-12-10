import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const verificationCheckInterval = Duration(seconds: 5);

/// US-GFT-01: "Vérifie ta boîte courriel" (architecture §5.1 steps 4 and 5).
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
          context.go('/');
        case OnboardingOutcome.legalOutdated:
          _stop();
          ref.read(signUpDraftProvider.notifier).legalOutdated();
          context.go('/inscription/conditions');
        case OnboardingOutcome.emailUnverified:
          break;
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
        ],
      ),
    );
  }
}
