import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum OnboardingOutcome {
  created,
  alreadyExists,
  legalOutdated,
  emailUnverified,
  unauthorized,
  failed,
}

/// `POST /v1/onboarding`: creates the gifto profile (architecture §5.1).
abstract class OnboardingClient {
  Future<OnboardingOutcome> submit({
    required String idToken,
    required bool ageAttested14Plus,
    required String termsVersion,
    required String privacyVersion,
  });
}

final onboardingClientProvider = Provider<OnboardingClient>(
  (ref) => ApiOnboardingClient(apiBaseUrl, http.Client()),
);

class ApiOnboardingClient implements OnboardingClient {
  ApiOnboardingClient(this._baseUrl, this._httpClient);

  final String _baseUrl;
  final http.Client _httpClient;

  @override
  Future<OnboardingOutcome> submit({
    required String idToken,
    required bool ageAttested14Plus,
    required String termsVersion,
    required String privacyVersion,
  }) async {
    final client = ApiClient(
      basePath: _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl,
      authentication: HttpBearerAuth()..accessToken = idToken,
    )..client = _httpClient;
    try {
      final response = await OnboardingApi(client)
          .onboardWithHttpInfo(
            OnboardingRequest(
              ageAttested14Plus: ageAttested14Plus,
              termsVersion: termsVersion,
              privacyVersion: privacyVersion,
            ),
          )
          .timeout(const Duration(seconds: 10));
      return switch (response.statusCode) {
        201 => OnboardingOutcome.created,
        409 =>
          _problemCode(response.bodyBytes) == 'legal_version_outdated'
              ? OnboardingOutcome.legalOutdated
              : OnboardingOutcome.alreadyExists,
        403 => OnboardingOutcome.emailUnverified,
        401 => OnboardingOutcome.unauthorized,
        _ => OnboardingOutcome.failed,
      };
    } on Object {
      return OnboardingOutcome.failed;
    }
  }
}

String? _problemCode(List<int> body) {
  try {
    final json = jsonDecode(utf8.decode(body));
    return json is Map<String, dynamic> ? json['code'] as String? : null;
  } on Object {
    return null;
  }
}
