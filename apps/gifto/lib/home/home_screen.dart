import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final AppLifecycleListener _lifecycle;

  /// Set when the account has no profile and signed in without a password
  /// (Google or Facebook only): home stays, with no name to edit.
  bool _profileNotFinished = false;
  bool _routing = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reloadIfSignedIn);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool get _signedIn {
    final session = ref.read(signedInUserProvider);
    return session is AsyncData<SignedInUser?> && session.value != null;
  }

  void _reloadIfSignedIn() {
    if (_signedIn && mounted) {
      unawaited(ref.read(meProfileProvider.notifier).reload());
    }
  }

  /// Applies the routing of design §5.2 to a loaded profile state.
  Future<void> _route(MeState state) async {
    if (_routing || !mounted) {
      return;
    }
    switch (state) {
      case MeSignedOut():
        if (!_signedIn) {
          return;
        }
        _routing = true;
        await signOut(ref);
      case MeOnboardingRequired(redirect: true):
        _routing = true;
        try {
          final account = await ref.read(authGatewayProvider).currentAccount();
          if (!mounted || account == null) {
            return;
          }
          if (!account.emailVerified) {
            context.go('/inscription/verification');
          } else if (account.providerIds.contains('password')) {
            context.go('/inscription/finaliser');
          } else {
            setState(() => _profileNotFinished = true);
          }
        } finally {
          _routing = false;
        }
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    ref.listen(offlineStatusProvider, (previous, next) {
      if (previous == OfflineStatus.offline && next == OfflineStatus.online) {
        _reloadIfSignedIn();
      }
    });
    ref.listen(meProfileProvider, (_, next) {
      final value = next.value;
      if (next is AsyncData<MeState> && value != null) {
        unawaited(_route(value));
      }
    });
    return Scaffold(
      appBar: AppBar(title: Text(l10n.homeTitle)),
      body: Center(
        child: switch (session) {
          AsyncData(value: final user?) => _SignedInHome(
            email: user.email,
            profileNotFinished: _profileNotFinished,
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

class _SignedInHome extends ConsumerWidget {
  const _SignedInHome({required this.email, required this.profileNotFinished});

  final String? email;
  final bool profileNotFinished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(meProfileProvider);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final email = this.email;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ..._nameArea(context, ref, me, offline),
        if (email != null) Text(l10n.homeAccount(email)),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => signOut(ref),
          child: Text(l10n.signOut),
        ),
      ],
    );
  }

  List<Widget> _nameArea(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<MeState> me,
    bool offline,
  ) {
    final l10n = AppLocalizations.of(context);
    if (profileNotFinished) {
      return const [];
    }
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
          onPressed: offline ? null : () => context.push('/profil/nom'),
          child: Text(
            profile.displayName == null
                ? l10n.addDisplayName
                : l10n.editDisplayName,
          ),
        ),
        if (offline) Text(l10n.displayNameOffline),
        const SizedBox(height: 16),
      ],
      MeOnboardingRequired(redirect: false) => retry,
      MeUnavailable() => retry,
      _ => const [SizedBox(height: 16)],
    };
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
