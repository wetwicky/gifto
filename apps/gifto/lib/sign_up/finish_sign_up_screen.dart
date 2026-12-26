import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/config/site_config.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/onboarding/onboarding_client.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Finish sign-up screen (finishSignUpTitle). A person who signed in
/// with an email that was not verified yet, and whose sign-up draft is gone.
/// The legal acceptance is asked again, because the accepted versions were
/// never recorded; the age is not, because an email account could only be
/// created after the age screen.
class FinishSignUpScreen extends ConsumerStatefulWidget {
  const FinishSignUpScreen({super.key});

  @override
  ConsumerState<FinishSignUpScreen> createState() => _FinishSignUpScreenState();
}

class _FinishSignUpScreenState extends ConsumerState<FinishSignUpScreen> {
  bool _acknowledged = false;
  LegalVersions? _versions;
  bool _versionsFailed = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadVersions();
  }

  Future<void> _loadVersions() async {
    setState(() => _versionsFailed = false);
    try {
      final versions = await ref.read(legalVersionsSourceProvider).fetch();
      if (mounted) {
        setState(() => _versions = versions);
      }
    } on Object {
      if (mounted) {
        setState(() => _versionsFailed = true);
      }
    }
  }

  Future<void> _open(String path) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).linkOpenFailed;
    bool opened;
    try {
      opened = await ref.read(openLinkProvider)(Uri.parse('$siteBaseUrl$path'));
    } on Object {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _continue() async {
    final versions = _versions;
    if (versions == null || _busy) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(authGatewayProvider);
    OnboardingOutcome outcome;
    try {
      outcome = await ref
          .read(onboardingClientProvider)
          .submit(
            idToken: await auth.freshIdToken(),
            ageAttested14Plus: true,
            termsVersion: versions.termsVersion,
            privacyVersion: versions.privacyVersion,
          );
    } on Object {
      outcome = OnboardingOutcome.failed;
    }
    if (!mounted) {
      return;
    }
    switch (outcome) {
      case OnboardingOutcome.created || OnboardingOutcome.alreadyExists:
        ref.read(meProfileProvider.notifier).profileCreated();
        context.go('/');
      case OnboardingOutcome.legalOutdated:
        setState(() {
          _busy = false;
          _acknowledged = false;
          _versions = null;
        });
        await _loadVersions();
      case OnboardingOutcome.emailUnverified:
        context.go(AppRoutes.signUpVerifyEmail);
      case OnboardingOutcome.unauthorized:
        await signOut(ref);
      case OnboardingOutcome.failed:
        setState(() {
          _busy = false;
          _error = l10n.finishSignUpFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Allowed through while the session was loading: signed out, go home.
    final session = ref.watch(signedInUserProvider);
    if (session is AsyncData<SignedInUser?> && session.value == null ||
        session is AsyncError<SignedInUser?>) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/');
        }
      });
    }
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.finishSignUpTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.finishSignUpBody),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => _open('/confidentialite'),
              child: Text(l10n.legalPrivacyPolicy),
            ),
            TextButton(
              onPressed: () => _open('/conditions'),
              child: Text(l10n.legalTerms),
            ),
            if (_versionsFailed) ...[
              Text(l10n.legalVersionsFailed),
              TextButton(
                onPressed: _loadVersions,
                child: Text(l10n.retryAction),
              ),
            ],
            CheckboxListTile(
              value: _acknowledged,
              onChanged: _versions == null
                  ? null
                  : (value) => setState(() => _acknowledged = value ?? false),
              title: Text(l10n.legalAcknowledge),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _acknowledged && _versions != null && !_busy
                  ? _continue
                  : null,
              child: Text(l10n.continueAction),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => signOut(ref),
              child: Text(l10n.signOut),
            ),
          ],
        ),
      ),
    );
  }
}
