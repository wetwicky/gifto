import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/home/home_screen.dart';
import 'package:gifto/lists/list_name_screen.dart';
import 'package:gifto/wishes/list_detail_screen.dart';
import 'package:gifto/wishes/wish_form_screen.dart';
import 'package:gifto/profile/profile_screen.dart';
import 'package:gifto/profile/display_name_screen.dart';
import 'package:gifto/sign_in/sign_in_screen.dart';
import 'package:gifto/sign_up/account_step_screen.dart';
import 'package:gifto/sign_up/finish_sign_up_screen.dart';
import 'package:gifto/sign_up/age_screen.dart';
import 'package:gifto/sign_up/legal_screen.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:gifto/sign_up/verify_email_screen.dart';
import 'package:go_router/go_router.dart';

const _ageRoute = '/inscription/age';
const _legalRoute = '/inscription/conditions';
const _accountRoute = '/inscription/compte';
const _verifyRoute = '/inscription/verification';
const _finishRoute = '/inscription/finaliser';
const _signUpPrefix = '/inscription/';
const _displayNameRoute = '/profil/nom';
const _profileRoute = '/profil';
const _newListRoute = '/listes/nouvelle';
const _renameListRoute = '/listes/:listId/renommer';
const _listDetailRoute = '/listes/:listId';
const _newWishRoute = '/listes/:listId/souhaits/nouveau';
const _editWishRoute = '/listes/:listId/souhaits/:wishId/modifier';

final routerProvider = Provider<GoRouter>((ref) {
  final startedBySignOut = ref.watch(startedBySignOutProvider);
  final router = GoRouter(
    initialLocation: startedBySignOut ? '/' : null,
    overridePlatformDefaultLocation: startedBySignOut,
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: _displayNameRoute,
        builder: (context, state) => const DisplayNameScreen(),
      ),
      GoRoute(
        path: _profileRoute,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: _newListRoute,
        builder: (context, state) => const ListNameScreen(),
      ),
      GoRoute(
        path: _renameListRoute,
        builder: (context, state) =>
            ListNameScreen(listId: state.pathParameters['listId']),
      ),
      GoRoute(
        path: _newWishRoute,
        builder: (context, state) =>
            WishFormScreen(listId: state.pathParameters['listId']!),
      ),
      GoRoute(
        path: _editWishRoute,
        builder: (context, state) => WishFormScreen(
          listId: state.pathParameters['listId']!,
          wishId: state.pathParameters['wishId'],
        ),
      ),
      GoRoute(
        path: _listDetailRoute,
        builder: (context, state) =>
            ListDetailScreen(listId: state.pathParameters['listId']!),
      ),
      GoRoute(
        path: '/connexion',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(path: _ageRoute, builder: (context, state) => const AgeScreen()),
      GoRoute(
        path: _legalRoute,
        builder: (context, state) => const LegalScreen(),
      ),
      GoRoute(
        path: _accountRoute,
        builder: (context, state) => const AccountStepScreen(),
      ),
      GoRoute(
        path: _verifyRoute,
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: _finishRoute,
        builder: (context, state) => const FinishSignUpScreen(),
      ),
    ],
    redirect: (context, state) {
      final path = state.uri.path;
      final draft = ref.read(signUpDraftProvider);
      if (path == _displayNameRoute ||
          path == _profileRoute ||
          path == _newListRoute ||
          path.startsWith('/listes/')) {
        final session = ref.read(signedInUserProvider);
        final signedOut =
            session is AsyncData<SignedInUser?> && session.value == null ||
            session is AsyncError<SignedInUser?>;
        return signedOut ? '/' : null;
      }
      if (!path.startsWith(_signUpPrefix)) {
        return null;
      }
      // The session is read, not watched: the router must not be rebuilt on
      // every auth change. While it loads, the target screen decides.
      final session = ref.read(signedInUserProvider);
      final signedOut =
          session is AsyncData<SignedInUser?> && session.value == null ||
          session is AsyncError<SignedInUser?>;
      if (path == _finishRoute) {
        // Reached with no draft: it only needs a signed-in person.
        return signedOut ? '/' : null;
      }
      // Someone who signed in with an unverified email has no draft: the
      // verification screen stays open for them (US-GFT-45).
      final resumed = path == _verifyRoute && !signedOut;
      if ((path == _legalRoute ||
              path == _accountRoute ||
              path == _verifyRoute) &&
          !draft.ageAttested14Plus &&
          !resumed) {
        return _ageRoute;
      }
      if ((path == _accountRoute || path == _verifyRoute) &&
          !draft.legalAccepted &&
          !resumed) {
        return _legalRoute;
      }
      return null;
    },
  );
  // Leaving sign-up forgets every step (ADR 0005), however it happens: go(),
  // pop() or the platform's Back (handlePopRoute). A redirect only sees the
  // first two, so the reset follows the location the router settles on.
  void forgetSignUpWhenLeft() {
    final delegate = router.routerDelegate;
    if (delegate.currentConfiguration.isEmpty) {
      return;
    }
    // The state follows the top page, pushed or not; the configuration's own
    // uri stays on the location the stack was built from.
    final path = delegate.state.uri.path;
    if (!path.startsWith(_signUpPrefix) &&
        ref.read(signUpDraftProvider).ageAttested14Plus) {
      ref.read(signUpDraftProvider.notifier).reset();
    }
  }

  router.routerDelegate.addListener(forgetSignUpWhenLeft);
  ref.onDispose(() {
    router.routerDelegate.removeListener(forgetSignUpWhenLeft);
    router.dispose();
  });
  return router;
});
