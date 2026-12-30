import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:material_ui/material_ui.dart';

class CurrencyDialog extends ConsumerStatefulWidget {
  const CurrencyDialog({super.key});

  @override
  ConsumerState<CurrencyDialog> createState() => _CurrencyDialogState();
}

class _CurrencyDialogState extends ConsumerState<CurrencyDialog> {
  late final TextEditingController _controller;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = ref.read(meProfileProvider).value;
    _controller = TextEditingController(
      text: state is MeReady ? state.profile.defaultCurrency ?? '' : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final currency = _controller.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      setState(() => _error = l10n.currencyInvalid);
      return;
    }
    final current = ref.read(meProfileProvider).value;
    if (current is! MeReady) {
      setState(() => _error = l10n.currencySaveFailed);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    MeSaveOutcome outcome;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _saving = false);
        return;
      }
      outcome = await ref
          .read(currencyClientProvider)
          .update(token, ifMatch: current.profile.etag, currency: currency);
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
        Navigator.of(context).pop();
        messenger.showSnackBar(SnackBar(content: Text(l10n.currencySaved)));
      case MeSaveInvalid():
        setState(() {
          _saving = false;
          _error = l10n.currencyInvalid;
        });
      case MeSaveConflict():
        await ref.read(meProfileProvider.notifier).reload();
        if (!mounted) {
          return;
        }
        final reloaded = ref.read(meProfileProvider).value;
        if (reloaded is MeSignedOut) {
          await signOut(ref);
          return;
        }
        setState(() {
          _saving = false;
          _error = reloaded is MeReady
              ? l10n.currencyConflict
              : l10n.currencySaveFailed;
        });
      case MeSaveOnboardingRequired():
        await ref.read(meProfileProvider.notifier).reload();
        if (mounted) {
          Navigator.of(context).pop();
        }
      case MeSaveUnauthorized():
        await signOut(ref);
      case MeSaveFailed():
        setState(() {
          _saving = false;
          _error = l10n.currencySaveFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    return AlertDialog(
      title: Text(l10n.currencyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('currencyCode'),
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.currencyTitle,
              helperText: l10n.currencyHint,
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) {
                setState(() => _error = null);
              }
            },
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelAction),
        ),
        FilledButton(
          key: const Key('saveCurrency'),
          onPressed: _saving || offline ? null : _save,
          child: Text(l10n.saveAction),
        ),
      ],
    );
  }
}
