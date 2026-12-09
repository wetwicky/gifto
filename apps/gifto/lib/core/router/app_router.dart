import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/home/home_screen.dart';
import 'package:gifto/sign_up/account_step_screen.dart';
import 'package:gifto/sign_up/age_screen.dart';
import 'package:gifto/sign_up/legal_screen.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:gifto/sign_up/verify_email_screen.dart';
import 'package:go_router/go_router.dart';

const _ageRoute = '/inscription/age';
const _legalRoute = '/inscription/conditions';
const _accountRoute = '/inscription/compte';
const _verifyRoute = '/inscription/verification';
const _signUpPrefix = '/inscription/';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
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
    ],
    redirect: (context, state) {
      final path = state.uri.path;
      final draft = ref.read(signUpDraftProvider);
      if (!path.startsWith(_signUpPrefix)) {
        if (draft.ageAttested14Plus) {
          ref.read(signUpDraftProvider.notifier).reset();
        }
        return null;
      }
      if ((path == _legalRoute ||
              path == _accountRoute ||
              path == _verifyRoute) &&
          !draft.ageAttested14Plus) {
        return _ageRoute;
      }
      if ((path == _accountRoute || path == _verifyRoute) &&
          !draft.legalAccepted) {
        return _legalRoute;
      }
      return null;
    },
  );
  ref.onDispose(router.dispose);
  return router;
});
