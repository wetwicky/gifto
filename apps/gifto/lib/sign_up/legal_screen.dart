import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/site_config.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// US-GFT-09: the privacy policy and terms, acknowledged before the account
/// step.
class LegalScreen extends ConsumerStatefulWidget {
  const LegalScreen({super.key});

  @override
  ConsumerState<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends ConsumerState<LegalScreen> {
  bool _acknowledged = false;

  Future<void> _open(String path) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).linkOpenFailed;
    bool opened;
    try {
      opened = await ref.read(openLinkProvider)(Uri.parse('$siteBaseUrl$path'));
    } on Object {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.legalTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton(
              onPressed: () => _open('/confidentialite'),
              child: Text(l10n.legalPrivacyPolicy),
            ),
            TextButton(
              onPressed: () => _open('/conditions'),
              child: Text(l10n.legalTerms),
            ),
            CheckboxListTile(
              value: _acknowledged,
              onChanged: (value) =>
                  setState(() => _acknowledged = value ?? false),
              title: Text(l10n.legalAcknowledge),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _acknowledged
                  ? () {
                      ref.read(signUpDraftProvider.notifier).acceptLegal();
                      context.pushReplacement('/inscription/compte');
                    }
                  : null,
              child: Text(l10n.continueAction),
            ),
          ],
        ),
      ),
    );
  }
}
