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
}
