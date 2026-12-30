import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

enum ReservationResult {
  loaded,
  created,
  cancelled,
  updated,
  conflict,
  unavailable,
  unauthorized,
  failed,
}

class OwnReservation {
  const OwnReservation(
    this.listId,
    this.wishId,
    this.createdAt,
    this.token, [
    this.visibility = 'nothing',
  ]);
  final String listId;
  final String wishId;
  final DateTime createdAt;
  final String token;
  final String visibility;
}

class OwnReservationReply {
  const OwnReservationReply(this.result, [this.items = const []]);
  final ReservationResult result;
  final List<OwnReservation> items;
}

class SharedReservation {
  const SharedReservation(
    this.wishId,
    this.displayName,
    this.isMine, [
    this.token,
    this.visibility,
  ]);
  final String wishId;
  final String? displayName;
  final bool isMine;
  final String? token;
  final String? visibility;
}

class ReservationListReply {
  const ReservationListReply(this.result, [this.items = const []]);
  final ReservationResult result;
  final List<SharedReservation> items;
}

abstract class ReservationClient {
  Future<ReservationListReply> list(String token, String listId);
  Future<OwnReservationReply> mine(String token);
  Future<ReservationResult> reserve(
    String token,
    String listId,
    String wishId, {
    String visibility = 'nothing',
  });
  Future<ReservationResult> setVisibility(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String visibility,
  );
  Future<ReservationListReply> ownerList(String token, String listId);
  Future<ReservationResult> cancel(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  );
}

final reservationClientProvider = Provider<ReservationClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiReservationClient(apiBaseUrl, client);
});

final _ownerReservationCacheProvider = Provider<_OwnerReservationCache>((ref) {
  ref.watch(signedInUserProvider);
  return _OwnerReservationCache();
});

class _OwnerReservationCache {
  final _items = <String, ReservationListReply>{};

  ReservationListReply? get(String listId) => _items[listId];

  void put(String listId, ReservationListReply reply) {
    _items.remove(listId);
    _items[listId] = ReservationListReply(
      reply.result,
      List.unmodifiable(reply.items),
    );
    if (_items.length > 50) _items.remove(_items.keys.first);
  }

  void remove(String listId) => _items.remove(listId);
}

final ownerReservationsProvider = FutureProvider.autoDispose
    .family<ReservationListReply, String>((ref, listId) async {
      final session = ref.watch(signedInUserProvider);
      final cache = ref.watch(_ownerReservationCacheProvider);
      final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
      if (session.isLoading ||
          session is! AsyncData<SignedInUser?> ||
          session.value == null) {
        return const ReservationListReply(ReservationResult.failed);
      }
      if (offline) {
        return cache.get(listId) ??
            const ReservationListReply(ReservationResult.failed);
      }
      var active = true;
      ref.onDispose(() => active = false);
      try {
        final token = await ref.read(authGatewayProvider).freshIdToken();
        if (!active) {
          return const ReservationListReply(ReservationResult.failed);
        }
        final reply = await ref
            .read(reservationClientProvider)
            .ownerList(token, listId);
        if (!active) {
          return const ReservationListReply(ReservationResult.failed);
        }
        if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
          return cache.get(listId) ??
              const ReservationListReply(ReservationResult.failed);
        }
        if (reply.result == ReservationResult.loaded) {
          cache.put(listId, reply);
        } else if (reply.result != ReservationResult.failed) {
          cache.remove(listId);
        }
        return reply;
      } on Object {
        return const ReservationListReply(ReservationResult.failed);
      }
    });

class ApiReservationClient implements ReservationClient {
  ApiReservationClient(this.baseUrl, this.httpClient);
  final String baseUrl;
  final http.Client httpClient;

  ListsApi _api(String token) => ListsApi(
    ApiClient(
      basePath: baseUrl.replaceFirst(RegExp(r'/$'), ''),
      authentication: HttpBearerAuth()..accessToken = token,
    )..client = httpClient,
  );

  @override
  Future<OwnReservationReply> mine(String token) async {
    try {
      final response = await _api(token)
          .getMyReservationsWithHttpInfo()
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return OwnReservationReply(_refusal(response.statusCode));
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return OwnReservationReply(
        ReservationResult.loaded,
        (body['items'] as List<dynamic>).map((value) {
          final item = value as Map<String, dynamic>;
          return OwnReservation(
            item['listId'] as String,
            item['wishId'] as String,
            DateTime.parse(item['createdAt'] as String),
            item['token'] as String,
            item['visibility'] as String? ?? 'nothing',
          );
        }).toList(),
      );
    } on Object {
      return const OwnReservationReply(ReservationResult.failed);
    }
  }

  @override
  Future<ReservationListReply> ownerList(String token, String listId) async {
    try {
      final response = await _api(token)
          .getOwnerReservationsWithHttpInfo(listId)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return ReservationListReply(_refusal(response.statusCode));
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return ReservationListReply(
        ReservationResult.loaded,
        (body['items'] as List<dynamic>).map((value) {
          final item = value as Map<String, dynamic>;
          return SharedReservation(
            item['wishId'] as String,
            item['displayName'] as String?,
            false,
          );
        }).toList(),
      );
    } on Object {
      return const ReservationListReply(ReservationResult.failed);
    }
  }

  @override
  Future<ReservationResult> setVisibility(
    String token,
    String listId,
    String wishId,
    String reservationToken,
    String visibility,
  ) async {
    try {
      final response = await _api(token)
          .setReservationVisibilityWithHttpInfo(
            listId,
            wishId,
            reservationToken,
            visibility,
          )
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 204
          ? ReservationResult.updated
          : _refusal(response.statusCode);
    } on Object {
      return ReservationResult.failed;
    }
  }

  @override
  Future<ReservationResult> cancel(
    String token,
    String listId,
    String wishId,
    String reservationToken,
  ) async {
    try {
      final response = await _api(token)
          .cancelReservationWithHttpInfo(listId, wishId, reservationToken)
          .timeout(const Duration(seconds: 10));
      return response.statusCode == 204
          ? ReservationResult.cancelled
          : _refusal(response.statusCode);
    } on Object {
      return ReservationResult.failed;
    }
  }

  @override
  Future<ReservationListReply> list(String token, String listId) async {
    try {
      final response = await _api(token)
          .getListReservationsWithHttpInfo(listId)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return ReservationListReply(_refusal(response.statusCode));
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return ReservationListReply(
        ReservationResult.loaded,
        (body['items'] as List<dynamic>).map((value) {
          final item = value as Map<String, dynamic>;
          return SharedReservation(
            item['wishId'] as String,
            item['displayName'] as String?,
            item['isMine'] as bool,
            item['token'] as String?,
            item['visibility'] as String?,
          );
        }).toList(),
      );
    } on Object {
      return const ReservationListReply(ReservationResult.failed);
    }
  }

  @override
  Future<ReservationResult> reserve(
    String token,
    String listId,
    String wishId, {
    String visibility = 'nothing',
  }) async {
    try {
      final response = await _api(token)
          .reserveWishWithHttpInfo(listId, wishId, visibility: visibility)
          .timeout(const Duration(seconds: 10));
      return switch (response.statusCode) {
        201 => ReservationResult.created,
        _ => _refusal(response.statusCode),
      };
    } on Object {
      return ReservationResult.failed;
    }
  }

  ReservationResult _refusal(int status) => switch (status) {
    409 => ReservationResult.conflict,
    403 || 404 => ReservationResult.unavailable,
    401 => ReservationResult.unauthorized,
    _ => ReservationResult.failed,
  };
}
