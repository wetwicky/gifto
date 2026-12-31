import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/home/home_screen.dart';
import 'package:gifto/events/events_screen.dart';
import 'package:gifto/sharing/sharing_screen.dart';
import 'package:gifto/sharing/shared_lists_screen.dart';
import 'package:gifto/invitations/invitations_screen.dart';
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
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final startedBySignOut = ref.watch(startedBySignOutProvider);
  final router = GoRouter(
    initialLocation: startedBySignOut ? '/' : null,
    overridePlatformDefaultLocation: startedBySignOut,
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: AppRoutes.events,
        builder: (context, state) => const EventsScreen(),
      ),
      GoRoute(
        path: AppRoutes.sharedLists,
        builder: (context, state) => const SharedListsScreen(),
      ),
      GoRoute(
        path: AppRoutes.sharedList,
        builder: (context, state) =>
            SharedListsScreen(listId: state.pathParameters['listId']!),
      ),
      GoRoute(
        path: AppRoutes.sharing,
        builder: (context, state) =>
            SharingScreen(listId: state.pathParameters['listId']!),
      ),
      GoRoute(
        path: AppRoutes.invitations,
        builder: (context, state) => const InvitationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.displayName,
        builder: (context, state) => const DisplayNameScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.newList,
        builder: (context, state) => const ListNameScreen(),
      ),
      GoRoute(
        path: AppRoutes.renameList,
        builder: (context, state) =>
            ListNameScreen(listId: state.pathParameters['listId']),
      ),
      GoRoute(
        path: AppRoutes.newWish,
        builder: (context, state) =>
            WishFormScreen(listId: state.pathParameters['listId']!),
      ),
      GoRoute(
        path: AppRoutes.editWish,
        builder: (context, state) => WishFormScreen(
          listId: state.pathParameters['listId']!,
          wishId: state.pathParameters['wishId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.listDetail,
        builder: (context, state) =>
            ListDetailScreen(listId: state.pathParameters['listId']!),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUpAge,
        builder: (context, state) => const AgeScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUpTerms,
        builder: (context, state) => const LegalScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUpAccount,
        builder: (context, state) => const AccountStepScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUpVerifyEmail,
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUpFinish,
        builder: (context, state) => const FinishSignUpScreen(),
      ),
    ],
    redirect: (context, state) {
      final path = state.uri.path;
      final draft = ref.read(signUpDraftProvider);
      if (path == AppRoutes.events ||
          path == AppRoutes.invitations ||
          path == AppRoutes.sharedLists ||
          path.startsWith('${AppRoutes.sharedLists}/') ||
          path == AppRoutes.displayName ||
          path == AppRoutes.profile ||
          path == AppRoutes.newList ||
          path.startsWith(AppRoutes.listsPrefix)) {
        final session = ref.read(signedInUserProvider);
        final signedOut =
            session is AsyncData<SignedInUser?> && session.value == null ||
            session is AsyncError<SignedInUser?>;
        return signedOut ? '/' : null;
      }
      if (!path.startsWith(AppRoutes.signUpPrefix)) {
        return null;
      }
      // The session is read, not watched: the router must not be rebuilt on
      // every auth change. While it loads, the target screen decides.
      final session = ref.read(signedInUserProvider);
      final signedOut =
          session is AsyncData<SignedInUser?> && session.value == null ||
          session is AsyncError<SignedInUser?>;
      if (path == AppRoutes.signUpFinish) {
        // Reached with no draft: it only needs a signed-in person.
        return signedOut ? '/' : null;
      }
      // Someone who signed in with an unverified email has no draft: the
      // verification screen stays open for them.
      final resumed = path == AppRoutes.signUpVerifyEmail && !signedOut;
      if ((path == AppRoutes.signUpTerms ||
              path == AppRoutes.signUpAccount ||
              path == AppRoutes.signUpVerifyEmail) &&
          !draft.ageAttested14Plus &&
          !resumed) {
        return AppRoutes.signUpAge;
      }
      if ((path == AppRoutes.signUpAccount ||
              path == AppRoutes.signUpVerifyEmail) &&
          !draft.legalAccepted &&
          !resumed) {
        return AppRoutes.signUpTerms;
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
    if (!path.startsWith(AppRoutes.signUpPrefix) &&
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
