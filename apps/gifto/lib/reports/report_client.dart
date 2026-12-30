import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum ReportResult { created, unauthorized, failed }

abstract class ReportClient {
  Future<ReportResult> submit(
    String token,
    String targetKind,
    String targetId,
    String reason,
  );
}

final reportClientProvider = Provider<ReportClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiReportClient(apiBaseUrl, client);
});

class ApiReportClient implements ReportClient {
  ApiReportClient(this.baseUrl, this.client);
  final String baseUrl;
  final http.Client client;

  @override
  Future<ReportResult> submit(
    String token,
    String targetKind,
    String targetId,
    String reason,
  ) async {
    try {
      final api = ReportsApi(
        ApiClient(
          basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
          authentication: HttpBearerAuth()..accessToken = token,
        )..client = client,
      );
      final response = await api
          .createReportWithHttpInfo(
            ReportRequest(
              targetKind: targetKind,
              targetId: targetId,
              reason: reason,
            ),
          )
          .timeout(const Duration(seconds: 10));
      return switch (response.statusCode) {
        201 => ReportResult.created,
        401 => ReportResult.unauthorized,
        _ => ReportResult.failed,
      };
    } on Object {
      return ReportResult.failed;
    }
  }
}
