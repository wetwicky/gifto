import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [Uri] outside the app (browser or system handler).
typedef OpenLink = Future<void> Function(Uri uri);

final openLinkProvider = Provider<OpenLink>((ref) {
  return (uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  };
});
