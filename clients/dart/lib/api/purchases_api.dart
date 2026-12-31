//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class PurchasesApi {
  PurchasesApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Create a shared purchase for my current reservation.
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
  /// * [CreateSharedPurchaseRequest] createSharedPurchaseRequest (required):
  Future<Response> createSharedPurchaseWithHttpInfo(String listId, String wishId, String token, CreateSharedPurchaseRequest createSharedPurchaseRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}/shared-purchase'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId);

    // ignore: prefer_final_locals
    Object? postBody = createSharedPurchaseRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'token', token));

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

  /// Create a shared purchase for my current reservation.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] token (required):
  ///
  /// * [CreateSharedPurchaseRequest] createSharedPurchaseRequest (required):
  Future<SharedPurchaseResponse?> createSharedPurchase(String listId, String wishId, String token, CreateSharedPurchaseRequest createSharedPurchaseRequest, { Future<void>? abortTrigger, }) async {
    final response = await createSharedPurchaseWithHttpInfo(listId, wishId, token, createSharedPurchaseRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SharedPurchaseResponse',) as SharedPurchaseResponse;
    
    }
    return null;
  }

  /// Read the shared purchase for my current reservation.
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
  Future<Response> getSharedPurchaseWithHttpInfo(String listId, String wishId, String token, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}/shared-purchase'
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
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Read the shared purchase for my current reservation.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] token (required):
  Future<SharedPurchaseResponse?> getSharedPurchase(String listId, String wishId, String token, { Future<void>? abortTrigger, }) async {
    final response = await getSharedPurchaseWithHttpInfo(listId, wishId, token, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SharedPurchaseResponse',) as SharedPurchaseResponse;
    
    }
    return null;
  }

  /// View my current in-app shared purchase invitations.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> getSharedPurchaseInvitationsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/me/shared-purchase-invitations';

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

  /// View my current in-app shared purchase invitations.
  Future<PurchaseInvitationCollection?> getSharedPurchaseInvitations({ Future<void>? abortTrigger, }) async {
    final response = await getSharedPurchaseInvitationsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'PurchaseInvitationCollection',) as PurchaseInvitationCollection;
    
    }
    return null;
  }

  /// Remove a participant before the purchase is settled.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] participantId (required):
  ///
  /// * [String] token (required):
  Future<Response> removeSharedPurchaseParticipantWithHttpInfo(String listId, String wishId, String participantId, String token, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}/shared-purchase/participants/{participantId}'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId)
      .replaceAll('{participantId}', participantId);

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

  /// Remove a participant before the purchase is settled.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] participantId (required):
  ///
  /// * [String] token (required):
  Future<SharedPurchaseResponse?> removeSharedPurchaseParticipant(String listId, String wishId, String participantId, String token, { Future<void>? abortTrigger, }) async {
    final response = await removeSharedPurchaseParticipantWithHttpInfo(listId, wishId, participantId, token, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SharedPurchaseResponse',) as SharedPurchaseResponse;
    
    }
    return null;
  }

  /// Set one participant's amount in the purchase currency.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] participantId (required):
  ///
  /// * [String] token (required):
  ///
  /// * [SetPurchaseParticipantRequest] setPurchaseParticipantRequest (required):
  Future<Response> setSharedPurchaseParticipantWithHttpInfo(String listId, String wishId, String participantId, String token, SetPurchaseParticipantRequest setPurchaseParticipantRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/lists/{listId}/wishes/{wishId}/shared-purchase/participants/{participantId}'
      .replaceAll('{listId}', listId)
      .replaceAll('{wishId}', wishId)
      .replaceAll('{participantId}', participantId);

    // ignore: prefer_final_locals
    Object? postBody = setPurchaseParticipantRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

      queryParams.addAll(_queryParams('', 'token', token));

    const contentTypes = <String>['application/json'];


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

  /// Set one participant's amount in the purchase currency.
  ///
  /// Parameters:
  ///
  /// * [String] listId (required):
  ///
  /// * [String] wishId (required):
  ///
  /// * [String] participantId (required):
  ///
  /// * [String] token (required):
  ///
  /// * [SetPurchaseParticipantRequest] setPurchaseParticipantRequest (required):
  Future<SharedPurchaseResponse?> setSharedPurchaseParticipant(String listId, String wishId, String participantId, String token, SetPurchaseParticipantRequest setPurchaseParticipantRequest, { Future<void>? abortTrigger, }) async {
    final response = await setSharedPurchaseParticipantWithHttpInfo(listId, wishId, participantId, token, setPurchaseParticipantRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'SharedPurchaseResponse',) as SharedPurchaseResponse;
    
    }
    return null;
  }
}
