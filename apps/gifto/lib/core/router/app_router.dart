import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/home/home_screen.dart';
import 'package:gifto/sign_up/account_step_screen.dart';
import 'package:gifto/sign_up/age_screen.dart';
import 'package:gifto/sign_up/legal_screen.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:go_router/go_router.dart';

const _ageRoute = '/inscription/age';
const _legalRoute = '/inscription/conditions';
const _accountRoute = '/inscription/compte';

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
    ],
    redirect: (context, state) {
      final draft = ref.read(signUpDraftProvider);
      final path = state.uri.path;
      if ((path == _legalRoute || path == _accountRoute) &&
          !draft.ageAttested14Plus) {
        return _ageRoute;
      }
      if (path == _accountRoute && !draft.legalAccepted) {
        return _legalRoute;
      }
      return null;
    },
  );
  ref.onDispose(router.dispose);
  return router;
});
