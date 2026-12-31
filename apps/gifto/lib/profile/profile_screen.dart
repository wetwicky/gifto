import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/profile/currency_dialog.dart';
import 'package:gifto/profile/data_export.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Profile screen holding the display name, the signed-in account, and
/// the sign-out action (signOut).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    final email = session.value?.email;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ..._nameArea(context, ref),
                  if (email != null) Text(l10n.homeAccount(email)),
                  const DataExportButton(),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => signOut(ref),
                    child: Text(l10n.signOut),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _nameArea(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(meProfileProvider);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final retry = [
      Text(l10n.profileLoadFailed),
      TextButton(
        onPressed: () => ref.read(meProfileProvider.notifier).reload(),
        child: Text(l10n.retryAction),
      ),
      const SizedBox(height: 16),
    ];
    if (me is AsyncLoading<MeState> && !me.hasValue) {
      return const [
        SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        SizedBox(height: 16),
      ];
    }
    return switch (me.value) {
      MeReady(:final profile) => [
        Text(
          profile.displayName == null
              ? l10n.homeDisplayNameNotSet
              : l10n.homeDisplayName(profile.displayName!),
        ),
        TextButton(
          onPressed: offline ? null : () => context.push(AppRoutes.displayName),
          child: Text(
            profile.displayName == null
                ? l10n.addDisplayName
                : l10n.editDisplayName,
          ),
        ),
        if (offline) Text(l10n.displayNameOffline),
        Text(
          profile.defaultCurrency == null
              ? l10n.currencyNotSet
              : l10n.currencyCurrent(profile.defaultCurrency!),
        ),
        TextButton(
          key: const Key('editCurrency'),
          onPressed: offline
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => const CurrencyDialog(),
                ),
          child: Text(l10n.currencyEdit),
        ),
        const SizedBox(height: 16),
      ],
      MeOnboardingRequired(redirect: false) => retry,
      MeUnavailable() => retry,
      _ => const [SizedBox(height: 16)],
    };
  }
}
