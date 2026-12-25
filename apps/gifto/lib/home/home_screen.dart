import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.homeTitle)),
      body: Center(
        child: switch (session) {
          AsyncData(value: final user?) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (user.email case final email?) Text(l10n.homeAccount(email)),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => signOut(ref),
                child: Text(l10n.signOut),
              ),
            ],
          ),
          AsyncData() => _StartButtons(l10n: l10n),
          // The session could not be read: say so, and still offer a way out
          // on a shared device (Review of PR #48, Q3).
          AsyncError() => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.sessionUnreadable),
              const SizedBox(height: 16),
              _StartButtons(l10n: l10n),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => signOut(ref),
                child: Text(l10n.signOut),
              ),
            ],
          ),
          AsyncLoading() => const CircularProgressIndicator(),
        },
      ),
    );
  }
}

/// Signed out: « Se connecter » (filled) and « Créer un compte » (outlined).
/// Signing in asks neither the age nor the legal texts (US-GFT-45).
class _StartButtons extends StatelessWidget {
  const _StartButtons({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton(
          key: const Key('signInStart'),
          onPressed: () => context.push('/connexion'),
          child: Text(l10n.signInStart),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => context.push('/inscription/age'),
          child: Text(l10n.signUpStart),
        ),
      ],
    );
  }
}
