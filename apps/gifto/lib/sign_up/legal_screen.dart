import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/site_config.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/onboarding/legal_versions.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Privacy policy and terms screen, acknowledged before the account
/// step.
class LegalScreen extends ConsumerStatefulWidget {
  const LegalScreen({super.key});

  @override
  ConsumerState<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends ConsumerState<LegalScreen> {
  bool _acknowledged = false;
  LegalVersions? _versions;
  bool _versionsFailed = false;

  @override
  void initState() {
    super.initState();
    _loadVersions();
  }

  // The versions are fetched when the screen opens, so the one recorded is
  // the one in force when the person accepts (architecture §5.1 step 2).
  Future<void> _loadVersions() async {
    setState(() => _versionsFailed = false);
    try {
      final versions = await ref.read(legalVersionsSourceProvider).fetch();
      if (mounted) {
        setState(() => _versions = versions);
      }
    } on Object {
      if (mounted) {
        setState(() => _versionsFailed = true);
      }
    }
  }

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
            if (_versionsFailed) ...[
              Text(l10n.legalVersionsFailed),
              TextButton(
                onPressed: _loadVersions,
                child: Text(l10n.retryAction),
              ),
            ],
            CheckboxListTile(
              value: _acknowledged,
              onChanged: _versions == null
                  ? null
                  : (value) => setState(() => _acknowledged = value ?? false),
              title: Text(l10n.legalAcknowledge),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _acknowledged && _versions != null
                  ? () {
                      ref
                          .read(signUpDraftProvider.notifier)
                          .acceptLegal(_versions!);
                      context.pushReplacement(
                        ref.read(signUpDraftProvider).accountCreated
                            ? AppRoutes.signUpVerifyEmail
                            : AppRoutes.signUpAccount,
                      );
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
