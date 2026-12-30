import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/display_name_rules.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Screen where the signed-in user sets the display name others see.
class DisplayNameScreen extends ConsumerStatefulWidget {
  const DisplayNameScreen({super.key});

  @override
  ConsumerState<DisplayNameScreen> createState() => _DisplayNameScreenState();
}

class _DisplayNameScreenState extends ConsumerState<DisplayNameScreen> {
  final _controller = TextEditingController();
  bool _prefilled = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _messageFor(AppLocalizations l10n, DisplayNameCheck check) =>
      switch (check) {
        DisplayNameRequired() => l10n.displayNameRequired,
        DisplayNameTooLong() => l10n.displayNameTooLong,
        DisplayNameInvalidCharacters() => l10n.displayNameInvalidCharacters,
        DisplayNameValid() => '',
      };

  String _messageForReason(AppLocalizations l10n, String? reason) =>
      switch (reason) {
        'required' || 'empty' => l10n.displayNameRequired,
        'too_long' => l10n.displayNameTooLong,
        'invalid_characters' => l10n.displayNameInvalidCharacters,
        _ => l10n.displayNameSaveFailed,
      };

  Future<void> _save() async {
    if (_saving || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final check = checkDisplayName(_controller.text);
    if (check is! DisplayNameValid) {
      setState(() => _error = _messageFor(l10n, check));
      return;
    }
    final current = ref.read(meProfileProvider).value;
    if (current is! MeReady) {
      context.go(AppRoutes.profile);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final auth = ref.read(authGatewayProvider);
    MeSaveOutcome outcome;
    try {
      final token = await auth.freshIdToken();
      if (!mounted) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _saving = false);
        return;
      }
      outcome = await ref
          .read(meClientProvider)
          .update(
            token,
            ifMatch: current.profile.etag,
            displayName: check.value,
          );
    } on Object {
      outcome = const MeSaveFailed();
    }
    if (!mounted) {
      return;
    }
    switch (outcome) {
      case MeSaved(:final profile):
        ref.read(meProfileProvider.notifier).saved(profile);
        final messenger = ScaffoldMessenger.of(context);
        context.go(AppRoutes.profile);
        messenger.showSnackBar(SnackBar(content: Text(l10n.displayNameSaved)));
      case MeSaveInvalid(:final reason):
        setState(() {
          _saving = false;
          _error = _messageForReason(l10n, reason);
        });
      case MeSaveConflict():
        await ref.read(meProfileProvider.notifier).reload();
        if (!mounted) {
          return;
        }
        final reloaded = ref.read(meProfileProvider).value;
        setState(() {
          _saving = false;
          if (reloaded is MeReady) {
            _controller.text = reloaded.profile.displayName ?? '';
            _error = l10n.displayNameConflict;
          } else {
            _error = l10n.displayNameSaveFailed;
          }
        });
        if (reloaded is MeSignedOut) {
          await signOut(ref);
        }
      case MeSaveOnboardingRequired():
        await ref.read(meProfileProvider.notifier).reload();
        if (mounted) {
          context.go(AppRoutes.profile);
        }
      case MeSaveUnauthorized():
        await signOut(ref);
      case MeSaveFailed():
        setState(() {
          _saving = false;
          _error = l10n.displayNameSaveFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    if (session is AsyncData<SignedInUser?> && session.value == null ||
        session is AsyncError<SignedInUser?>) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go(AppRoutes.profile);
        }
      });
    }
    final me = ref.watch(meProfileProvider);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final ready = me.value;
    if (!_prefilled && ready is MeReady) {
      _prefilled = true;
      _controller.text = ready.profile.displayName ?? '';
    }
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.displayNameTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) => TextField(
              key: const Key('displayName'),
              controller: _controller,
              decoration: InputDecoration(
                labelText: l10n.displayNameLabel,
                helperText: l10n.displayNameHint,
                counterText: l10n.characterCounter(
                  displayNameLength(value.text.trim()),
                  displayNameMaxCharacters,
                ),
              ),
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.nickname],
              onChanged: (_) {
                if (_error != null) {
                  setState(() => _error = null);
                }
              },
              onSubmitted: (_) => _save(),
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
            key: const Key('saveDisplayName'),
            onPressed: _saving || offline || ready is! MeReady ? null : _save,
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.saveAction),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go(AppRoutes.profile),
            child: Text(l10n.cancelAction),
          ),
        ],
      ),
    );
  }
}
