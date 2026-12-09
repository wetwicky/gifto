import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Where US-GFT-01 adds email and password. Reachable only after the age
/// screen and the policy and terms acknowledgement.
class AccountStepScreen extends StatelessWidget {
  const AccountStepScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountStepTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l10n.accountStepPending),
      ),
    );
  }
}
