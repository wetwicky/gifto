//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class InvitationsApi {
  InvitationsApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Accept a received invitation
  ///
  /// Accept a pending invitation to the signed-in person's verified email.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [InvitationDecisionRequest] invitationDecisionRequest (required):
  Future<Response> acceptInvitationWithHttpInfo(InvitationDecisionRequest invitationDecisionRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/invitations/accept';

    // ignore: prefer_final_locals
    Object? postBody = invitationDecisionRequest;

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

  /// Accept a received invitation
  ///
  /// Accept a pending invitation to the signed-in person's verified email.
  ///
  /// Parameters:
  ///
  /// * [InvitationDecisionRequest] invitationDecisionRequest (required):
  Future<void> acceptInvitation(InvitationDecisionRequest invitationDecisionRequest, { Future<void>? abortTrigger, }) async {
    final response = await acceptInvitationWithHttpInfo(invitationDecisionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Decline a received invitation
  ///
  /// Decline a pending invitation to the signed-in person's verified email.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [InvitationDecisionRequest] invitationDecisionRequest (required):
  Future<Response> declineInvitationWithHttpInfo(InvitationDecisionRequest invitationDecisionRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/invitations/decline';

    // ignore: prefer_final_locals
    Object? postBody = invitationDecisionRequest;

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

  /// Decline a received invitation
  ///
  /// Decline a pending invitation to the signed-in person's verified email.
  ///
  /// Parameters:
  ///
  /// * [InvitationDecisionRequest] invitationDecisionRequest (required):
  Future<void> declineInvitation(InvitationDecisionRequest invitationDecisionRequest, { Future<void>? abortTrigger, }) async {
    final response = await declineInvitationWithHttpInfo(invitationDecisionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// View received invitations
  ///
  /// Pending invitations to the signed-in person's verified email.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> getInvitationsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/invitations';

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

  /// View received invitations
  ///
  /// Pending invitations to the signed-in person's verified email.
  Future<InvitationCollection?> getInvitations({ Future<void>? abortTrigger, }) async {
    final response = await getInvitationsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'InvitationCollection',) as InvitationCollection;
    
    }
    return null;
  }

  /// Send a connection invitation
  ///
  /// Invite an email address to connect.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [InvitationRequest] invitationRequest (required):
  Future<Response> sendInvitationWithHttpInfo(InvitationRequest invitationRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/invitations';

    // ignore: prefer_final_locals
    Object? postBody = invitationRequest;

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

  /// Send a connection invitation
  ///
  /// Invite an email address to connect.
  ///
  /// Parameters:
  ///
  /// * [InvitationRequest] invitationRequest (required):
  Future<void> sendInvitation(InvitationRequest invitationRequest, { Future<void>? abortTrigger, }) async {
    final response = await sendInvitationWithHttpInfo(invitationRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }
}
