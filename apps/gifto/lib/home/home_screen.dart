import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/lists/lists_view.dart';
import 'package:gifto/lists/my_lists.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/core/router/app_routes.dart';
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
    // Offline, a reload can only fail and would replace the cached lists
    // and profile; coming back online reloads them.
    if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    if (_signedIn && mounted) {
      unawaited(ref.read(meProfileProvider.notifier).reload());
      if (ref.read(myListsProvider).hasValue) {
        unawaited(ref.read(myListsProvider.notifier).reload());
      }
    }
  }

  /// Applies profile-driven onboarding routing to a loaded profile state.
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
            context.go(AppRoutes.signUpVerifyEmail);
          } else if (account.providerIds.contains('password')) {
            context.go(AppRoutes.signUpFinish);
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
      appBar: _appBar(l10n, session),
      floatingActionButton:
          session is AsyncData<SignedInUser?> &&
              session.value != null &&
              !_profileNotFinished &&
              ref.watch(meProfileProvider).value is MeReady
          ? const CreateListFab()
          : null,
      body: switch (session) {
        AsyncData(value: _?) => _SignedInHome(
          profileNotFinished: _profileNotFinished,
        ),
        _ => Center(
          child: switch (session) {
            AsyncData() => _StartButtons(l10n: l10n),
            // The session could not be read: say so, and still offer a way out
            // on a shared device.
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
      },
    );
  }

  PreferredSizeWidget _appBar(
    AppLocalizations l10n,
    AsyncValue<SignedInUser?> session,
  ) {
    if (session is! AsyncData<SignedInUser?> || session.value == null) {
      return AppBar(title: Text(l10n.homeTitle));
    }
    return AppBar(
      title: Text(l10n.listsTitle),
      actions: [
        IconButton(
          key: const Key('eventsButton'),
          tooltip: l10n.eventsTitle,
          icon: const Icon(Icons.event_outlined),
          onPressed: () => context.push(AppRoutes.events),
        ),
        IconButton(
          key: const Key('sharedListsButton'),
          tooltip: l10n.sharedListsTitle,
          icon: const Icon(Icons.folder_shared_outlined),
          onPressed: () => context.push(AppRoutes.sharedLists),
        ),
        IconButton(
          key: const Key('invitationsButton'),
          tooltip: l10n.invitationsTooltip,
          icon: const Icon(Icons.people_outline),
          onPressed: () => context.push(AppRoutes.invitations),
        ),
        IconButton(
          key: const Key('profileButton'),
          tooltip: l10n.profileTooltip,
          icon: const Icon(Icons.person_outline),
          onPressed: () => context.push(AppRoutes.profile),
        ),
      ],
    );
  }
}

class _SignedInHome extends ConsumerWidget {
  const _SignedInHome({required this.profileNotFinished});

  final bool profileNotFinished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(meProfileProvider);
    final retry = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.profileLoadFailed),
          TextButton(
            onPressed: () => ref.read(meProfileProvider.notifier).reload(),
            child: Text(l10n.retryAction),
          ),
        ],
      ),
    );
    if (profileNotFinished) {
      return const SizedBox.shrink();
    }
    if (me is AsyncLoading<MeState> && !me.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    return switch (me.value) {
      MeReady() => const ListsView(),
      MeOnboardingRequired(redirect: false) => retry,
      MeUnavailable() => retry,
      _ => const SizedBox.shrink(),
    };
  }
}

/// Signed out: signInStart (filled) and signUpStart (outlined).
/// Signing in asks neither the age nor the legal texts.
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
          onPressed: () => context.push(AppRoutes.signIn),
          child: Text(l10n.signInStart),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => context.push(AppRoutes.signUpAge),
          child: Text(l10n.signUpStart),
        ),
      ],
    );
  }
}
