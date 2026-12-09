import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.homeTitle)),
      body: Center(
        child: FilledButton(
          onPressed: () => context.push('/inscription/age'),
          child: Text(l10n.signUpStart),
        ),
      ),
    );
  }
}
