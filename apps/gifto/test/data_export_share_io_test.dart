import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/profile/data_export_share_io.dart';

void main() {
  test('native export removes its temporary file after sharing', () async {
    final cache = await Directory.systemTemp.createTemp('gifto-export-test-');
    try {
      var called = false;
      await shareExport(
        Uint8List.fromList([1, 2, 3]),
        Rect.zero,
        () async => true,
        cacheDirectory: () async => cache,
        share: (params) async {
          called = true;
          final file = File(params.files!.single.path);
          expect(await file.readAsBytes(), [1, 2, 3]);
          expect(params.fileNameOverrides, ['gifto-data.json']);
        },
      );
      expect(called, isTrue);
      expect(await cache.list().toList(), isEmpty);
    } finally {
      await cache.delete();
    }
  });

  test(
    'native export removes its file and does not share if the account changed',
    () async {
      final cache = await Directory.systemTemp.createTemp('gifto-export-test-');
      try {
        var called = false;
        await expectLater(
          shareExport(
            Uint8List.fromList([1]),
            Rect.zero,
            () async => false,
            cacheDirectory: () async => cache,
            share: (_) async => called = true,
          ),
          throwsStateError,
        );
        expect(called, isFalse);
        expect(await cache.list().toList(), isEmpty);
      } finally {
        await cache.delete();
      }
    },
  );
}
