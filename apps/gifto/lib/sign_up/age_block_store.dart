import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Device-local `ageScreenBlockedUntil` flag (ADR 0005).
///
/// A deterrent against an immediate retry, not a security control.
abstract interface class AgeBlockStore {
  Future<DateTime?> read();
  Future<void> write(DateTime until);
}

final ageBlockStoreProvider = Provider<AgeBlockStore>((ref) {
  return SecureAgeBlockStore(const FlutterSecureStorage());
});

/// Secure storage on mobile, `localStorage` on the web.
class SecureAgeBlockStore implements AgeBlockStore {
  SecureAgeBlockStore(this._storage);

  static const _key = 'ageScreenBlockedUntil';

  final FlutterSecureStorage _storage;

  @override
  Future<DateTime?> read() async {
    final value = await _storage.read(key: _key);
    return value == null ? null : DateTime.tryParse(value);
  }

  @override
  Future<void> write(DateTime until) {
    return _storage.write(key: _key, value: until.toUtc().toIso8601String());
  }
}
