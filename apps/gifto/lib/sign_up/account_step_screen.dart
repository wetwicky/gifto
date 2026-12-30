import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const minPasswordLength = 12;

/// Email and password step, after the age screen and the policy and
/// terms (architecture §5.1 step 3). Passwords need 12 characters, with no
/// composition rule (§9.1).
class AccountStepScreen extends ConsumerStatefulWidget {
  const AccountStepScreen({super.key});

  @override
  ConsumerState<AccountStepScreen> createState() => _AccountStepScreenState();
}

class _AccountStepScreenState extends ConsumerState<AccountStepScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_password.text.length < minPasswordLength) {
      setState(() => _error = l10n.passwordTooShort);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final outcome = await ref
        .read(authGatewayProvider)
        .createAccount(email: _email.text.trim(), password: _password.text);
    if (!mounted) {
      return;
    }
    if (outcome == CreateAccountOutcome.created) {
      ref.read(signUpDraftProvider.notifier).accountWasCreated();
      context.pushReplacement(AppRoutes.signUpVerifyEmail);
      return;
    }
    setState(() {
      _busy = false;
      _error = switch (outcome) {
        CreateAccountOutcome.emailAlreadyInUse => l10n.emailAlreadyInUse,
        CreateAccountOutcome.invalidEmail => l10n.emailInvalid,
        CreateAccountOutcome.weakPassword => l10n.passwordRefused,
        _ => l10n.accountCreationFailed,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountStepTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            key: const Key('email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: l10n.emailLabel),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('password'),
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: l10n.passwordLabel,
              helperText: l10n.passwordHint,
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (error == l10n.emailAlreadyInUse)
            TextButton(
              onPressed: () => context.push(AppRoutes.signIn),
              child: Text(l10n.goToSignIn),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(l10n.createAccountAction),
          ),
        ],
      ),
    );
  }
}
