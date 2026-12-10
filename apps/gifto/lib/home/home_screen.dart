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
          // Not signed in, or the session could not be read: show no account.
          AsyncData() || AsyncError() => FilledButton(
            onPressed: () => context.push('/inscription/age'),
            child: Text(l10n.signUpStart),
          ),
          AsyncLoading() => const CircularProgressIndicator(),
        },
      ),
    );
  }
}
