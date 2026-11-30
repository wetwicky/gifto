import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto/core/offline/offline_status.dart';

const healthProbeInterval = Duration(seconds: 30);

final healthCheckUriProvider = Provider<Uri>((ref) {
  final base = apiBaseUrl.endsWith('/')
      ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
      : apiBaseUrl;
  return Uri.parse('$base/health');
});

/// Calls `GET /health` through [OfflineStatusController.send] immediately,
/// then every [healthProbeInterval] while the app is resumed.
final healthProbeProvider = Provider<void>((ref) {
  final uri = ref.watch(healthCheckUriProvider);
  Timer? timer;

  void send() {
    if (!ref.mounted) {
      return;
    }
    unawaited(ref.read(offlineStatusProvider.notifier).send(uri));
  }

  void start() {
    timer?.cancel();
    send();
    timer = Timer.periodic(healthProbeInterval, (_) => send());
  }

  void stop() {
    timer?.cancel();
    timer = null;
  }

  final lifecycle = AppLifecycleListener(
    onStateChange: (state) {
      if (state == AppLifecycleState.resumed) {
        start();
      } else {
        stop();
      }
    },
  );

  ref.onDispose(() {
    lifecycle.dispose();
    stop();
  });

  final state = WidgetsBinding.instance.lifecycleState;
  if (state == null || state == AppLifecycleState.resumed) {
    start();
  }
});
