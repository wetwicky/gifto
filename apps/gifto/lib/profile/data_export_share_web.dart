import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

Future<void> shareExport(
  Uint8List data,
  Rect origin,
  Future<bool> Function() isCurrent,
) async {
  if (!await isCurrent()) throw StateError('Session or connection changed.');
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(data, mimeType: 'application/json')],
      fileNameOverrides: ['gifto-data.json'],
      sharePositionOrigin: origin,
    ),
  );
}
