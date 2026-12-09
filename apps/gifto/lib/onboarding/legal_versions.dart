import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/site_config.dart';
import 'package:http/http.dart' as http;

/// Versions of the terms and the privacy policy, opaque strings compared
/// only for equality (architecture §4.3).
class LegalVersions {
  const LegalVersions({
    required this.termsVersion,
    required this.privacyVersion,
  });

  final String termsVersion;
  final String privacyVersion;
}

/// Where the current versions come from: the static file
/// `SITE_BASE_URL/legal/versions.json` (architecture §4.3, §5.1).
abstract class LegalVersionsSource {
  Future<LegalVersions> fetch();
}

final legalVersionsSourceProvider = Provider<LegalVersionsSource>(
  (ref) => HttpLegalVersionsSource(siteBaseUrl, http.Client()),
);

class HttpLegalVersionsSource implements LegalVersionsSource {
  HttpLegalVersionsSource(String baseUrl, this._client)
    : _uri = Uri.parse(
        '${baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl}'
        '/legal/versions.json',
      );

  final Uri _uri;
  final http.Client _client;

  @override
  Future<LegalVersions> fetch() async {
    final response = await _client
        .get(_uri)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', _uri);
    }
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map<String, dynamic> ||
        json['schemaVersion'] != 1 ||
        json['termsVersion'] is! String ||
        json['privacyVersion'] is! String) {
      throw FormatException('Unexpected legal versions file', json);
    }
    return LegalVersions(
      termsVersion: json['termsVersion'] as String,
      privacyVersion: json['privacyVersion'] as String,
    );
  }
}
