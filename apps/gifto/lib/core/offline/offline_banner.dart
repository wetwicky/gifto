import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:material_ui/material_ui.dart';

class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(offlineStatusProvider);
    if (status != OfflineStatus.offline) {
      return const SizedBox.shrink();
    }

    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(AppLocalizations.of(context).offlineBanner),
        ),
      ),
    );
  }
}
