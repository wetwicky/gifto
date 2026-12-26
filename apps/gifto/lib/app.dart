import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/l10n/language_preference_store.dart';
import 'package:gifto/core/l10n/locale_resolution.dart';
import 'package:gifto/core/offline/health_probe.dart';
import 'package:gifto/core/offline/offline_banner.dart';
import 'package:gifto/core/router/app_router.dart';
import 'package:material_ui/material_ui.dart';

class GiftoApp extends ConsumerWidget {
  const GiftoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(healthProbeProvider);
    final router = ref.watch(routerProvider);
    final preference = LanguagePreferenceScope.maybeOf(context)?.value;

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      routerConfig: router,
      locale: preference,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: (locales, supported) => resolveGiftoLocale(
        preference: null,
        platformLocales: locales,
        supported: supported,
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      builder: (context, child) {
        return Column(
          children: [
            const OfflineBanner(),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}
