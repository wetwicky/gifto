import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Sign in with an email address and password. No age question
/// and no legal step: the account already exists.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscure = true;
  bool _busy = false;
  bool _leaving = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// An "@" between two non-empty parts. Loose on purpose: Firebase decides.
  static bool _looksLikeEmail(String email) {
    final at = email.indexOf('@');
    return at > 0 && at < email.length - 1;
  }

  Future<void> _submit() async {
    if (_busy) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final email = _email.text.trim();
    final String? problem;
    if (email.isEmpty) {
      problem = l10n.signInEmailRequired;
    } else if (!_looksLikeEmail(email)) {
      problem = l10n.signInInvalidEmail;
    } else if (_password.text.isEmpty) {
      problem = l10n.signInPasswordRequired;
    } else {
      problem = null;
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final outcome = await ref
        .read(authGatewayProvider)
        .signIn(email: email, password: _password.text);
    if (!mounted) {
      return;
    }
    switch (outcome) {
      case SignInOutcome.signedInVerified:
        _leaving = true;
        TextInput.finishAutofillContext();
        context.go('/');
      case SignInOutcome.signedInUnverified:
        _leaving = true;
        TextInput.finishAutofillContext();
        context.go(AppRoutes.signUpVerifyEmail);
      case SignInOutcome.invalidCredentials ||
          SignInOutcome.invalidEmail ||
          SignInOutcome.tooManyRequests ||
          SignInOutcome.networkFailed ||
          SignInOutcome.failed:
        setState(() {
          _busy = false;
          _password.clear();
          _error = switch (outcome) {
            SignInOutcome.invalidCredentials => l10n.signInInvalidCredentials,
            SignInOutcome.invalidEmail => l10n.signInInvalidEmail,
            SignInOutcome.tooManyRequests => l10n.signInTooManyRequests,
            SignInOutcome.networkFailed => l10n.signInNetworkFailed,
            _ => l10n.signInFailed,
          };
        });
        _passwordFocus.requestFocus();
    }
  }

  /// Opened while signed in (web deep link, browser Back): leave for home,
  /// or for the verification screen when the email is not verified yet.
  Future<void> _leaveIfSignedIn() async {
    if (_leaving) {
      return;
    }
    _leaving = true;
    var verified = false;
    try {
      verified = await ref.read(authGatewayProvider).reloadEmailVerified();
    } on Object {
      verified = false;
    }
    if (mounted) {
      context.go(verified ? AppRoutes.home : AppRoutes.signUpVerifyEmail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (ref.watch(signedInUserProvider) case AsyncData(value: _?)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _leaveIfSignedIn());
    }
    final error = _error;
    final toggleLabel = _obscure ? l10n.showPassword : l10n.hidePassword;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  decoration: InputDecoration(labelText: l10n.emailLabel),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('password'),
                  controller: _password,
                  focusNode: _passwordFocus,
                  obscureText: _obscure,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l10n.passwordLabel,
                    suffixIcon: IconButton(
                      tooltip: toggleLabel,
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.signInAction),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.push(AppRoutes.signUpAge),
            child: Text(l10n.signInNoAccount),
          ),
        ],
      ),
    );
  }
}
