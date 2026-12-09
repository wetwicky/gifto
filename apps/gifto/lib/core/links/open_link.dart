import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [Uri] outside the app (browser or system handler). Completes with
/// false when nothing could open it.
typedef OpenLink = Future<bool> Function(Uri uri);

final openLinkProvider = Provider<OpenLink>((ref) {
  return (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
});
