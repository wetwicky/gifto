//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class ListsApi {
  ListsApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Cancel only my own reservation, even when list access has been revoked.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] token (required):
  Future<Response> cancelReservationWithHttpInfo(String listId, String wishId, String token, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}/reservation'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'token', token));

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Cancel only my own reservation, even when list access has been revoked.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] token (required):
  Future<void> cancelReservation(String listId, String wishId, String token, { Future<void>? abortTrigger, }) async {
    final response = await cancelReservationWithHttpInfo(listId, wishId, token, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Create a wishlist.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [ListNameRequest] listNameRequest (required):
  Future<Response> createListWithHttpInfo(ListNameRequest listNameRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists';

    // ignore: prefer_final_locals
    Object? postBody = listNameRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Create a wishlist.
  ///
  /// Parameters:
  ///
  /// * [ListNameRequest] listNameRequest (required):
  Future<ListSummary?> createList(ListNameRequest listNameRequest, { Future<void>? abortTrigger, }) async {
    final response = await createListWithHttpInfo(listNameRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListSummary',) as ListSummary;
    
    }
    return null;
  }

  /// Add a wish to a wishlist I own.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [WishRequest] wishRequest (required):
  Future<Response> createWishWithHttpInfo(String listId, WishRequest wishRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes'
      .replaceAll('{listId}', listId);

    // ignore: prefer_final_locals
    Object? postBody = wishRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Add a wish to a wishlist I own.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [WishRequest] wishRequest (required):
  Future<Wish?> createWish(String listId, WishRequest wishRequest, { Future<void>? abortTrigger, }) async {
    final response = await createWishWithHttpInfo(listId, wishRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Wish',) as Wish;
    
    }
    return null;
  }

  /// Delete a wishlist I own, with its wishes. Reservations on those wishes are released.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] ifMatch:
  ///   Optional. The etag of the list; if sent and stale, nothing is deleted.
  Future<Response> deleteListWithHttpInfo(String listId, { String? ifMatch, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}'
      .replaceAll('{listId}', listId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (ifMatch != null) {
      headerParams[r'If-Match'] = parameterToString(ifMatch);
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Delete a wishlist I own, with its wishes. Reservations on those wishes are released.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] ifMatch:
  ///   Optional. The etag of the list; if sent and stale, nothing is deleted.
  Future<void> deleteList(String listId, { String? ifMatch, Future<void>? abortTrigger, }) async {
    final response = await deleteListWithHttpInfo(listId, ifMatch: ifMatch, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Remove a wish from a wishlist I own. A reservation on it is released.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] ifMatch:
  ///   Optional. The etag of the wish; if sent and stale, nothing is deleted.
  Future<Response> deleteWishWithHttpInfo(String listId, String wishId, { String? ifMatch, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (ifMatch != null) {
      headerParams[r'If-Match'] = parameterToString(ifMatch);
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Remove a wish from a wishlist I own. A reservation on it is released.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] ifMatch:
  ///   Optional. The etag of the wish; if sent and stale, nothing is deleted.
  Future<void> deleteWish(String listId, String wishId, { String? ifMatch, Future<void>? abortTrigger, }) async {
    final response = await deleteWishWithHttpInfo(listId, wishId, ifMatch: ifMatch, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// My active connections with stable ids, display names and versions.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> getConnectionsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/connections';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// My active connections with stable ids, display names and versions.
  Future<ConnectionCollection?> getConnections({ Future<void>? abortTrigger, }) async {
    final response = await getConnectionsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ConnectionCollection',) as ConnectionCollection;
    
    }
    return null;
  }

  /// A wishlist I own or that a connection shared with me, with wishes oldest first. No reservation or grant identities.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<Response> getListWithHttpInfo(String listId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}'
      .replaceAll('{listId}', listId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// A wishlist I own or that a connection shared with me, with wishes oldest first. No reservation or grant identities.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<ListDetail?> getList(String listId, { Future<void>? abortTrigger, }) async {
    final response = await getListWithHttpInfo(listId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListDetail',) as ListDetail;
    
    }
    return null;
  }

  /// Reservation status for wishes on a list shared with me; unavailable to the list owner.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<Response> getListReservationsWithHttpInfo(String listId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/reservations'
      .replaceAll('{listId}', listId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Reservation status for wishes on a list shared with me; unavailable to the list owner.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<ReservationStatusCollection?> getListReservations(String listId, { Future<void>? abortTrigger, }) async {
    final response = await getListReservationsWithHttpInfo(listId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ReservationStatusCollection',) as ReservationStatusCollection;
    
    }
    return null;
  }

  /// Connections and grants for a wishlist I own.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<Response> getListSharingWithHttpInfo(String listId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/sharing'
      .replaceAll('{listId}', listId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Connections and grants for a wishlist I own.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<ListSharing?> getListSharing(String listId, { Future<void>? abortTrigger, }) async {
    final response = await getListSharingWithHttpInfo(listId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListSharing',) as ListSharing;
    
    }
    return null;
  }

  /// List my reservation identifiers, including when list access has been revoked.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> getMyReservationsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/my-reservations';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// List my reservation identifiers, including when list access has been revoked.
  Future<OwnReservationCollection?> getMyReservations({ Future<void>? abortTrigger, }) async {
    final response = await getMyReservationsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'OwnReservationCollection',) as OwnReservationCollection;
    
    }
    return null;
  }

  /// Reservation information explicitly visible to the list owner.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<Response> getOwnerReservationsWithHttpInfo(String listId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/owner-reservations'
      .replaceAll('{listId}', listId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Reservation information explicitly visible to the list owner.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  Future<OwnerReservationCollection?> getOwnerReservations(String listId, { Future<void>? abortTrigger, }) async {
    final response = await getOwnerReservationsWithHttpInfo(listId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'OwnerReservationCollection',) as OwnerReservationCollection;
    
    }
    return null;
  }

  /// Active wishlists explicitly shared with me by my connections.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> getSharedListsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/shared-lists';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Active wishlists explicitly shared with me by my connections.
  Future<SharedListCollection?> getSharedLists({ Future<void>? abortTrigger, }) async {
    final response = await getSharedListsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SharedListCollection',) as SharedListCollection;
    
    }
    return null;
  }

  /// The signed-in person's active wishlists, oldest first.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listMyListsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// The signed-in person's active wishlists, oldest first.
  Future<ListCollection?> listMyLists({ Future<void>? abortTrigger, }) async {
    final response = await listMyListsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListCollection',) as ListCollection;
    
    }
    return null;
  }

  /// Remove my connection without cancelling reservations.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] connectionId (required):
  ///
  /// * [String] version (required):
  Future<Response> removeConnectionWithHttpInfo(String connectionId, String version, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/connections/{connectionId}'
      .replaceAll('{connectionId}', connectionId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'version', version));

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Remove my connection without cancelling reservations.
  ///
  /// Parameters:
  ///
  /// * [String] connectionId (required):
  ///
  /// * [String] version (required):
  Future<void> removeConnection(String connectionId, String version, { Future<void>? abortTrigger, }) async {
    final response = await removeConnectionWithHttpInfo(connectionId, version, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Rename a wishlist I own.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag of the list returned by the last GET /v1/lists, POST or PATCH.
  ///
  /// * [ListNameRequest] listNameRequest (required):
  Future<Response> renameListWithHttpInfo(String listId, String ifMatch, ListNameRequest listNameRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}'
      .replaceAll('{listId}', listId);

    // ignore: prefer_final_locals
    Object? postBody = listNameRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'If-Match'] = parameterToString(ifMatch);

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'PATCH',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Rename a wishlist I own.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag of the list returned by the last GET /v1/lists, POST or PATCH.
  ///
  /// * [ListNameRequest] listNameRequest (required):
  Future<ListSummary?> renameList(String listId, String ifMatch, ListNameRequest listNameRequest, { Future<void>? abortTrigger, }) async {
    final response = await renameListWithHttpInfo(listId, ifMatch, listNameRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'ListSummary',) as ListSummary;
    
    }
    return null;
  }

  /// Reserve a wish on a list shared with me. Hidden from the owner by default.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] visibility:
  Future<Response> reserveWishWithHttpInfo(String listId, String wishId, { String? visibility, Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}/reservation'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (visibility != null) {
      queryParams.addAll(_queryParams('', 'visibility', visibility));
    }

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Reserve a wish on a list shared with me. Hidden from the owner by default.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] visibility:
  Future<void> reserveWish(String listId, String wishId, { String? visibility, Future<void>? abortTrigger, }) async {
    final response = await reserveWishWithHttpInfo(listId, wishId, visibility: visibility, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Change what the list owner sees about my reservation.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] token (required):
  ///
  /// * [String] visibility (required):
  Future<Response> setReservationVisibilityWithHttpInfo(String listId, String wishId, String token, String visibility, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}/reservation/visibility'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'token', token));
      queryParams.addAll(_queryParams('', 'visibility', visibility));

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Change what the list owner sees about my reservation.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] token (required):
  ///
  /// * [String] visibility (required):
  Future<void> setReservationVisibility(String listId, String wishId, String token, String visibility, { Future<void>? abortTrigger, }) async {
    final response = await setReservationVisibilityWithHttpInfo(listId, wishId, token, visibility, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Grant access to one of my active connections. Send the list etag in If-Match.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] connectionId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag returned by the last read of the list or its sharing settings.
  Future<Response> shareListWithHttpInfo(String listId, String connectionId, String ifMatch, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/sharing/{connectionId}'
      .replaceAll('{listId}', listId)
      .replaceAll('{connectionId}', connectionId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'If-Match'] = parameterToString(ifMatch);

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Grant access to one of my active connections. Send the list etag in If-Match.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] connectionId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag returned by the last read of the list or its sharing settings.
  Future<void> shareList(String listId, String connectionId, String ifMatch, { Future<void>? abortTrigger, }) async {
    final response = await shareListWithHttpInfo(listId, connectionId, ifMatch, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Revoke a grant on a wishlist I own, even if the connection is no longer active. Send the list etag in If-Match.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] connectionId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag returned by the last read of the list or its sharing settings.
  Future<Response> unshareListWithHttpInfo(String listId, String connectionId, String ifMatch, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/sharing/{connectionId}'
      .replaceAll('{listId}', listId)
      .replaceAll('{connectionId}', connectionId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'If-Match'] = parameterToString(ifMatch);

    const contentTypes = <String>[];


    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Revoke a grant on a wishlist I own, even if the connection is no longer active. Send the list etag in If-Match.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] connectionId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag returned by the last read of the list or its sharing settings.
  Future<void> unshareList(String listId, String connectionId, String ifMatch, { Future<void>? abortTrigger, }) async {
    final response = await unshareListWithHttpInfo(listId, connectionId, ifMatch, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Change the name, notes and links of a wish on a wishlist I own.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag of the wish returned by the last read, POST or PATCH.
  ///
  /// * [WishRequest] wishRequest (required):
  Future<Response> updateWishWithHttpInfo(String listId, String wishId, String ifMatch, WishRequest wishRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId);

    // ignore: prefer_final_locals
    Object? postBody = wishRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'If-Match'] = parameterToString(ifMatch);

    const contentTypes = <String>['application/json'];


    return apiClient.invokeAPI(
      path,
      'PATCH',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Change the name, notes and links of a wish on a wishlist I own.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] ifMatch (required):
  ///   The etag of the wish returned by the last read, POST or PATCH.
  ///
  /// * [WishRequest] wishRequest (required):
  Future<Wish?> updateWish(String listId, String wishId, String ifMatch, WishRequest wishRequest, { Future<void>? abortTrigger, }) async {
    final response = await updateWishWithHttpInfo(listId, wishId, ifMatch, wishRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'Wish',) as Wish;
    
    }
    return null;
  }
}
