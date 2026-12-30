import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

/// The signed-in person's profile as returned by /v1/me, with its ETag.
class MeProfile {
  const MeProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.etag,
    this.defaultCurrency,
  });

  final String id;
  final String? email;
  final String? displayName;
  final String etag;
  final String? defaultCurrency;

  @override
  bool operator ==(Object other) =>
      other is MeProfile &&
      other.id == id &&
      other.email == email &&
      other.displayName == displayName &&
      other.defaultCurrency == defaultCurrency &&
      other.etag == etag;

  @override
  int get hashCode =>
      Object.hash(id, email, displayName, defaultCurrency, etag);
}

sealed class MeLoadOutcome {
  const MeLoadOutcome();
}

final class MeLoaded extends MeLoadOutcome {
  const MeLoaded(this.profile);

  final MeProfile profile;

  @override
  bool operator ==(Object other) =>
      other is MeLoaded && other.profile == profile;

  @override
  int get hashCode => profile.hashCode;
}

final class MeLoadOnboardingRequired extends MeLoadOutcome {
  const MeLoadOnboardingRequired();
}

final class MeLoadUnauthorized extends MeLoadOutcome {
  const MeLoadUnauthorized();
}

final class MeLoadFailed extends MeLoadOutcome {
  const MeLoadFailed();
}

sealed class MeSaveOutcome {
  const MeSaveOutcome();
}

final class MeSaved extends MeSaveOutcome {
  const MeSaved(this.profile);

  final MeProfile profile;
}

final class MeSaveInvalid extends MeSaveOutcome {
  const MeSaveInvalid(this.reason);

  /// The server's `reason` (required, empty, too_long, invalid_characters), if any.
  final String? reason;
}

final class MeSaveConflict extends MeSaveOutcome {
  const MeSaveConflict();
}

final class MeSaveOnboardingRequired extends MeSaveOutcome {
  const MeSaveOnboardingRequired();
}

final class MeSaveUnauthorized extends MeSaveOutcome {
  const MeSaveUnauthorized();
}

final class MeSaveFailed extends MeSaveOutcome {
  const MeSaveFailed();
}

/// `GET` and `PATCH /v1/me`.
abstract class MeClient {
  Future<MeLoadOutcome> get(String idToken);

  Future<MeSaveOutcome> update(
    String idToken, {
    required String ifMatch,
    required String displayName,
  });
}

final meClientProvider = Provider<MeClient>(
  (ref) => ApiMeClient(apiBaseUrl, http.Client()),
);

abstract class CurrencyClient {
  Future<MeSaveOutcome> update(
    String idToken, {
    required String ifMatch,
    required String currency,
  });
}

final currencyClientProvider = Provider<CurrencyClient>(
  (ref) => ApiCurrencyClient(apiBaseUrl, http.Client()),
);

class ApiCurrencyClient implements CurrencyClient {
  ApiCurrencyClient(this._baseUrl, this._httpClient);

  final String _baseUrl;
  final http.Client _httpClient;

  @override
  Future<MeSaveOutcome> update(
    String idToken, {
    required String ifMatch,
    required String currency,
  }) async {
    final client = ApiClient(
      basePath: _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl,
      authentication: HttpBearerAuth()..accessToken = idToken,
    )..client = _httpClient;
    try {
      final response = await ProfileApi(client)
          .updateDefaultCurrencyWithHttpInfo(
            ifMatch,
            UpdateCurrencyRequest(currency: currency),
          )
          .timeout(const Duration(seconds: 10));
      return switch (response.statusCode) {
        200 => switch (_loaded(response)) {
          MeLoaded(:final profile) => MeSaved(profile),
          _ => const MeSaveFailed(),
        },
        400 => const MeSaveInvalid('invalid_currency'),
        401 => const MeSaveUnauthorized(),
        403 when _problemCode(response.bodyBytes) == 'onboarding_required' =>
          const MeSaveOnboardingRequired(),
        412 => const MeSaveConflict(),
        _ => const MeSaveFailed(),
      };
    } on Object {
      return const MeSaveFailed();
    }
  }
}

class ApiMeClient implements MeClient {
  ApiMeClient(this._baseUrl, this._httpClient);

  final String _baseUrl;
  final http.Client _httpClient;

  static const _timeout = Duration(seconds: 10);

  ProfileApi _api(String idToken) {
    final client = ApiClient(
      basePath: _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl,
      authentication: HttpBearerAuth()..accessToken = idToken,
    )..client = _httpClient;
    return ProfileApi(client);
  }

  @override
  Future<MeLoadOutcome> get(String idToken) async {
    try {
      final response = await _api(idToken)
          .getMeWithHttpInfo()
          .timeout(_timeout);
      return switch (response.statusCode) {
        200 => _loaded(response) ?? const MeLoadFailed(),
        401 => const MeLoadUnauthorized(),
        403 when _problemCode(response.bodyBytes) == 'onboarding_required' =>
          const MeLoadOnboardingRequired(),
        _ => const MeLoadFailed(),
      };
    } on Object {
      return const MeLoadFailed();
    }
  }

  @override
  Future<MeSaveOutcome> update(
    String idToken, {
    required String ifMatch,
    required String displayName,
  }) async {
    try {
      final response = await _api(idToken)
          .updateMeWithHttpInfo(
            ifMatch,
            UpdateMeRequest(displayName: displayName),
          )
          .timeout(_timeout);
      return switch (response.statusCode) {
        200 => switch (_loaded(response)) {
          MeLoaded(:final profile) => MeSaved(profile),
          _ => const MeSaveFailed(),
        },
        400 => MeSaveInvalid(_problemField(response.bodyBytes, 'reason')),
        401 => const MeSaveUnauthorized(),
        403 when _problemCode(response.bodyBytes) == 'onboarding_required' =>
          const MeSaveOnboardingRequired(),
        412 => const MeSaveConflict(),
        _ => const MeSaveFailed(),
      };
    } on Object {
      return const MeSaveFailed();
    }
  }
}

MeLoaded? _loaded(http.Response response) {
  final etag = response.headers['etag'];
  if (etag == null) {
    return null;
  }
  try {
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map<String, dynamic>) {
      return null;
    }
    return MeLoaded(
      MeProfile(
        id: json['id'] as String,
        email: json['email'] as String?,
        displayName: json['displayName'] as String?,
        defaultCurrency: json['defaultCurrency'] as String?,
        etag: etag,
      ),
    );
  } on Object {
    return null;
  }
}

String? _problemCode(List<int> body) => _problemField(body, 'code');

String? _problemField(List<int> body, String field) {
  try {
    final json = jsonDecode(utf8.decode(body));
    final value = json is Map<String, dynamic> ? json[field] : null;
    return value is String ? value : null;
  } on Object {
    return null;
  }
}
