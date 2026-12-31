import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareExport(
  Uint8List data,
  Rect origin,
  Future<bool> Function() isCurrent, {
  Future<Directory> Function()? cacheDirectory,
  Future<void> Function(ShareParams)? share,
}) async {
  final cache = await (cacheDirectory ?? getTemporaryDirectory)();
  final directory = await cache.createTemp('gifto-export-');
  final file = File(
    '${directory.path}${Platform.pathSeparator}gifto-data.json',
  );
  try {
    await file.writeAsBytes(data, flush: true);
    if (!await isCurrent()) throw StateError('Session or connection changed.');
    final params = ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      fileNameOverrides: ['gifto-data.json'],
      sharePositionOrigin: origin,
    );
    if (share != null) {
      await share(params);
    } else {
      await SharePlus.instance.share(params);
    }
  } finally {
    try {
      if (await file.exists()) await file.delete();
      await directory.delete();
    } on FileSystemException {
      // The OS may already have removed the temporary file.
    }
  }
}
