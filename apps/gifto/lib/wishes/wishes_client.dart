import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/config/api_config.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:gifto_api/api.dart';
import 'package:http/http.dart' as http;

/// A wish on a wishlist, as returned by /v1/lists/{listId} and wish writes.
class WishItem {
  const WishItem({
    required this.id,
    required this.name,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.etag,
    this.links = const [],
    this.amount,
  });

  final String id;
  final String name;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String etag;
  final List<String> links;
  final WishPrice? amount;

  @override
  bool operator ==(Object other) =>
      other is WishItem &&
      other.id == id &&
      other.name == name &&
      other.notes == notes &&
      listEquals(other.links, links) &&
      other.amount == amount &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.etag == etag;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    notes,
    createdAt,
    updatedAt,
    etag,
    Object.hashAll(links),
    amount,
  );
}

/// A wishlist with its wishes, oldest first (GET /v1/lists/{listId}).
class WishlistDetail {
  const WishlistDetail({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.etag,
    required this.wishes,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String etag;
  final List<WishItem> wishes;

  WishlistDetail copyWith({
    String? name,
    DateTime? updatedAt,
    String? etag,
    List<WishItem>? wishes,
  }) => WishlistDetail(
    id: id,
    name: name ?? this.name,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    etag: etag ?? this.etag,
    wishes: wishes ?? this.wishes,
  );
}

sealed class ListDetailLoadOutcome {
  const ListDetailLoadOutcome();
}

final class ListDetailLoaded extends ListDetailLoadOutcome {
  const ListDetailLoaded(this.detail);

  final WishlistDetail detail;
}

final class ListDetailNotFound extends ListDetailLoadOutcome {
  const ListDetailNotFound();
}

final class ListDetailOnboardingRequired extends ListDetailLoadOutcome {
  const ListDetailOnboardingRequired();
}

final class ListDetailUnauthorized extends ListDetailLoadOutcome {
  const ListDetailUnauthorized();
}

final class ListDetailFailed extends ListDetailLoadOutcome {
  const ListDetailFailed();
}

sealed class WishWriteOutcome {
  const WishWriteOutcome();
}

final class WishWritten extends WishWriteOutcome {
  const WishWritten(this.wish);

  final WishItem wish;
}

final class WishWriteInvalid extends WishWriteOutcome {
  const WishWriteInvalid({required this.field, required this.reason});

  final String? field;
  final String? reason;
}

final class WishWriteLimitReached extends WishWriteOutcome {
  const WishWriteLimitReached();
}

final class WishWriteNotFound extends WishWriteOutcome {
  const WishWriteNotFound();
}

final class WishWriteConflict extends WishWriteOutcome {
  const WishWriteConflict();
}

final class WishWriteOnboardingRequired extends WishWriteOutcome {
  const WishWriteOnboardingRequired();
}

final class WishWriteUnauthorized extends WishWriteOutcome {
  const WishWriteUnauthorized();
}

final class WishWriteFailed extends WishWriteOutcome {
  const WishWriteFailed();
}

sealed class WishDeleteOutcome {
  const WishDeleteOutcome();
}

final class WishDeleted extends WishDeleteOutcome {
  const WishDeleted();
}

final class WishDeleteNotFound extends WishDeleteOutcome {
  const WishDeleteNotFound();
}

final class WishDeleteConflict extends WishDeleteOutcome {
  const WishDeleteConflict();
}

final class WishDeleteOnboardingRequired extends WishDeleteOutcome {
  const WishDeleteOnboardingRequired();
}

final class WishDeleteUnauthorized extends WishDeleteOutcome {
  const WishDeleteUnauthorized();
}

final class WishDeleteFailed extends WishDeleteOutcome {
  const WishDeleteFailed();
}

/// `GET /v1/lists/{listId}` and `POST/PATCH/DELETE /v1/lists/{listId}/wishes`.
abstract class WishesClient {
  Future<ListDetailLoadOutcome> getDetail(String idToken, String listId);

  Future<WishWriteOutcome> create(
    String idToken,
    String listId, {
    required String name,
    String? notes,
    List<String>? links,
    WishPrice? amount,
  });

  Future<WishWriteOutcome> update(
    String idToken,
    String listId,
    String wishId, {
    required String ifMatch,
    required String name,
    String? notes,
    List<String>? links,
    WishPrice? amount,
  });

  Future<WishDeleteOutcome> delete(
    String idToken,
    String listId,
    String wishId, {
    String? ifMatch,
  });
}

final wishesClientProvider = Provider<WishesClient>(
  (ref) => ApiWishesClient(apiBaseUrl, http.Client()),
);

class ApiWishesClient implements WishesClient {
  ApiWishesClient(this._baseUrl, this._httpClient);

  final String _baseUrl;
  final http.Client _httpClient;

  static const _timeout = Duration(seconds: 10);

  ListsApi _api(String idToken) {
    final client = ApiClient(
      basePath: _baseUrl.endsWith('/')
          ? _baseUrl.substring(0, _baseUrl.length - 1)
          : _baseUrl,
      authentication: HttpBearerAuth()..accessToken = idToken,
    )..client = _httpClient;
    return ListsApi(client);
  }

  @override
  Future<ListDetailLoadOutcome> getDetail(String idToken, String listId) async {
    try {
      final response = await _api(idToken)
          .getListWithHttpInfo(listId)
          .timeout(_timeout);
      return switch (response.statusCode) {
        200 => _detail(response) ?? const ListDetailFailed(),
        401 => const ListDetailUnauthorized(),
        403
            when _problemField(response.bodyBytes, 'code') ==
                'onboarding_required' =>
          const ListDetailOnboardingRequired(),
        404 => const ListDetailNotFound(),
        _ => const ListDetailFailed(),
      };
    } on Object {
      return const ListDetailFailed();
    }
  }

  @override
  Future<WishWriteOutcome> create(
    String idToken,
    String listId, {
    required String name,
    String? notes,
    List<String>? links,
    WishPrice? amount,
  }) async {
    try {
      final response = await _api(idToken)
          .createWishWithHttpInfo(
            listId,
            WishRequest(
              name: name,
              notes: notes,
              links: links,
              amount: amount == null
                  ? null
                  : WishAmountRequest(
                      tenThousandths: amount.tenThousandths,
                      currency: amount.currency,
                    ),
            ),
          )
          .timeout(_timeout);
      return switch (response.statusCode) {
        201 => _written(response),
        404 => const WishWriteNotFound(),
        409
            when _problemField(response.bodyBytes, 'code') ==
                'wish_limit_reached' =>
          const WishWriteLimitReached(),
        _ => _writeRefusal(response),
      };
    } on Object {
      return const WishWriteFailed();
    }
  }

  @override
  Future<WishWriteOutcome> update(
    String idToken,
    String listId,
    String wishId, {
    required String ifMatch,
    required String name,
    String? notes,
    List<String>? links,
    WishPrice? amount,
  }) async {
    try {
      final response = await _api(idToken)
          .updateWishWithHttpInfo(
            listId,
            wishId,
            ifMatch,
            WishRequest(
              name: name,
              notes: notes,
              links: links,
              amount: amount == null
                  ? null
                  : WishAmountRequest(
                      tenThousandths: amount.tenThousandths,
                      currency: amount.currency,
                    ),
            ),
          )
          .timeout(_timeout);
      return switch (response.statusCode) {
        200 => _written(response),
        404 => const WishWriteNotFound(),
        412 => const WishWriteConflict(),
        _ => _writeRefusal(response),
      };
    } on Object {
      return const WishWriteFailed();
    }
  }

  @override
  Future<WishDeleteOutcome> delete(
    String idToken,
    String listId,
    String wishId, {
    String? ifMatch,
  }) async {
    try {
      final response = await _api(idToken)
          .deleteWishWithHttpInfo(listId, wishId, ifMatch: ifMatch)
          .timeout(_timeout);
      return switch (response.statusCode) {
        204 => const WishDeleted(),
        401 => const WishDeleteUnauthorized(),
        403
            when _problemField(response.bodyBytes, 'code') ==
                'onboarding_required' =>
          const WishDeleteOnboardingRequired(),
        404 => const WishDeleteNotFound(),
        412 => const WishDeleteConflict(),
        _ => const WishDeleteFailed(),
      };
    } on Object {
      return const WishDeleteFailed();
    }
  }
}

WishWriteOutcome _written(http.Response response) {
  final wish = _wish(_json(response.bodyBytes));
  return wish == null ? const WishWriteFailed() : WishWritten(wish);
}

WishWriteOutcome _writeRefusal(http.Response response) =>
    switch (response.statusCode) {
      400 => WishWriteInvalid(
        field: _problemField(response.bodyBytes, 'field'),
        reason: _problemField(response.bodyBytes, 'reason'),
      ),
      401 => const WishWriteUnauthorized(),
      403
          when _problemField(response.bodyBytes, 'code') ==
              'onboarding_required' =>
        const WishWriteOnboardingRequired(),
      _ => const WishWriteFailed(),
    };

ListDetailLoaded? _detail(http.Response response) {
  final json = _json(response.bodyBytes);
  if (json is! Map<String, dynamic>) {
    return null;
  }
  final id = json['id'];
  final name = json['name'];
  final createdAt = DateTime.tryParse('${json['createdAt']}');
  final updatedAt = DateTime.tryParse('${json['updatedAt']}');
  final etag = json['etag'];
  final rawWishes = json['wishes'];
  if (id is! String ||
      name is! String ||
      createdAt == null ||
      updatedAt == null ||
      etag is! String ||
      rawWishes is! List) {
    return null;
  }
  final wishes = <WishItem>[];
  for (final item in rawWishes) {
    final parsed = _wish(item);
    if (parsed == null) {
      return null;
    }
    wishes.add(parsed);
  }
  return ListDetailLoaded(
    WishlistDetail(
      id: id,
      name: name,
      createdAt: createdAt,
      updatedAt: updatedAt,
      etag: etag,
      wishes: List.unmodifiable(wishes),
    ),
  );
}

WishItem? _wish(Object? json) {
  if (json is! Map<String, dynamic>) {
    return null;
  }
  final id = json['id'];
  final name = json['name'];
  final notes = json['notes'];
  final links = json['links'];
  final amount = json['amount'];
  final createdAt = DateTime.tryParse('${json['createdAt']}');
  final updatedAt = DateTime.tryParse('${json['updatedAt']}');
  final etag = json['etag'];
  if (id is! String ||
      name is! String ||
      (notes != null && notes is! String) ||
      (links != null &&
          (links is! List || links.any((value) => value is! String))) ||
      (amount != null &&
          (amount is! Map ||
              amount['tenThousandths'] is! int ||
              (amount['tenThousandths'] as int) < 0 ||
              (amount['tenThousandths'] as int) > 999999999999 ||
              amount['currency'] is! String)) ||
      createdAt == null ||
      updatedAt == null ||
      etag is! String) {
    return null;
  }
  return WishItem(
    id: id,
    name: name,
    notes: notes as String?,
    links: links == null ? const [] : List<String>.unmodifiable(links as List),
    amount: amount == null
        ? null
        : WishPrice(
            amount['tenThousandths'] as int,
            amount['currency'] as String,
          ),
    createdAt: createdAt,
    updatedAt: updatedAt,
    etag: etag,
  );
}

Object? _json(List<int> body) {
  try {
    return jsonDecode(utf8.decode(body));
  } on Object {
    return null;
  }
}

String? _problemField(List<int> body, String field) {
  final json = _json(body);
  final value = json is Map<String, dynamic> ? json[field] : null;
  return value is String ? value : null;
}
