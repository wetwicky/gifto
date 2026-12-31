//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;


class EventsApi {
  EventsApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Create a dated event with connected participants.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateEventRequest] createEventRequest (required):
  Future<Response> createEventWithHttpInfo(CreateEventRequest createEventRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/events';

    // ignore: prefer_final_locals
    Object? postBody = createEventRequest;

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

  /// Create a dated event with connected participants.
  ///
  /// Parameters:
  ///
  /// * [CreateEventRequest] createEventRequest (required):
  Future<EventResponse?> createEvent(CreateEventRequest createEventRequest, { Future<void>? abortTrigger, }) async {
    final response = await createEventWithHttpInfo(createEventRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'EventResponse',) as EventResponse;
    
    }
    return null;
  }

  /// Create an undated exchange with proposed dates.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateEventPollRequest] createEventPollRequest (required):
  Future<Response> createEventPollWithHttpInfo(CreateEventPollRequest createEventPollRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/event-polls';

    // ignore: prefer_final_locals
    Object? postBody = createEventPollRequest;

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

  /// Create an undated exchange with proposed dates.
  ///
  /// Parameters:
  ///
  /// * [CreateEventPollRequest] createEventPollRequest (required):
  Future<EventPollResponse?> createEventPoll(CreateEventPollRequest createEventPollRequest, { Future<void>? abortTrigger, }) async {
    final response = await createEventPollWithHttpInfo(createEventPollRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'EventPollResponse',) as EventPollResponse;
    
    }
    return null;
  }

  /// Choose a proposed date and create the exchange event.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///
  /// * [FinalizeEventPollRequest] finalizeEventPollRequest (required):
  Future<Response> finalizeEventPollWithHttpInfo(String eventId, FinalizeEventPollRequest finalizeEventPollRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/event-polls/{eventId}/finalize'
      .replaceAll('{eventId}', eventId);

    // ignore: prefer_final_locals
    Object? postBody = finalizeEventPollRequest;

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

  /// Choose a proposed date and create the exchange event.
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///
  /// * [FinalizeEventPollRequest] finalizeEventPollRequest (required):
  Future<void> finalizeEventPoll(String eventId, FinalizeEventPollRequest finalizeEventPollRequest, { Future<void>? abortTrigger, }) async {
    final response = await finalizeEventPollWithHttpInfo(eventId, finalizeEventPollRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Read an event visible to the signed-in participant.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  Future<Response> getEventWithHttpInfo(String eventId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/events/{eventId}'
      .replaceAll('{eventId}', eventId);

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

  /// Read an event visible to the signed-in participant.
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  Future<EventResponse?> getEvent(String eventId, { Future<void>? abortTrigger, }) async {
    final response = await getEventWithHttpInfo(eventId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'EventResponse',) as EventResponse;
    
    }
    return null;
  }

  /// Read only my own exchange recipient.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  Future<Response> getMyEventDrawWithHttpInfo(String eventId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/events/{eventId}/draw'
      .replaceAll('{eventId}', eventId);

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

  /// Read only my own exchange recipient.
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  Future<EventDrawResponse?> getMyEventDraw(String eventId, { Future<void>? abortTrigger, }) async {
    final response = await getMyEventDrawWithHttpInfo(eventId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'EventDrawResponse',) as EventDrawResponse;
    
    }
    return null;
  }

  /// Read my undated exchanges and their vote totals.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listEventPollsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/event-polls';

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

  /// Read my undated exchanges and their vote totals.
  Future<EventPollCollection?> listEventPolls({ Future<void>? abortTrigger, }) async {
    final response = await listEventPollsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'EventPollCollection',) as EventPollCollection;
    
    }
    return null;
  }

  /// Events visible to the signed-in participant.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listEventsWithHttpInfo({ Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/events';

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

  /// Events visible to the signed-in participant.
  Future<EventCollection?> listEvents({ Future<void>? abortTrigger, }) async {
    final response = await listEventsWithHttpInfo(abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty && response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(await _decodeBodyBytes(response), 'EventCollection',) as EventCollection;
    
    }
    return null;
  }

  /// Run the exchange draw once per occurrence, as its organizer.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  Future<Response> runEventDrawWithHttpInfo(String eventId, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/events/{eventId}/draw'
      .replaceAll('{eventId}', eventId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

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

  /// Run the exchange draw once per occurrence, as its organizer.
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  Future<void> runEventDraw(String eventId, { Future<void>? abortTrigger, }) async {
    final response = await runEventDrawWithHttpInfo(eventId, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Run the exchange draw using explicitly supplied excluded pairings.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///
  /// * [DrawExclusionRequest] drawExclusionRequest (required):
  Future<Response> runEventDrawWithExclusionsWithHttpInfo(String eventId, DrawExclusionRequest drawExclusionRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/events/{eventId}/draw-with-exclusions'
      .replaceAll('{eventId}', eventId);

    // ignore: prefer_final_locals
    Object? postBody = drawExclusionRequest;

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

  /// Run the exchange draw using explicitly supplied excluded pairings.
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///
  /// * [DrawExclusionRequest] drawExclusionRequest (required):
  Future<void> runEventDrawWithExclusions(String eventId, DrawExclusionRequest drawExclusionRequest, { Future<void>? abortTrigger, }) async {
    final response = await runEventDrawWithExclusionsWithHttpInfo(eventId, drawExclusionRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Replace my votes for proposed dates.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///
  /// * [EventPollVoteRequest] eventPollVoteRequest (required):
  Future<Response> voteEventPollWithHttpInfo(String eventId, EventPollVoteRequest eventPollVoteRequest, { Future<void>? abortTrigger, }) async {
    // ignore: prefer_const_declarations
    final path = r'/v1/event-polls/{eventId}/votes'
      .replaceAll('{eventId}', eventId);

    // ignore: prefer_final_locals
    Object? postBody = eventPollVoteRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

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

  /// Replace my votes for proposed dates.
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///
  /// * [EventPollVoteRequest] eventPollVoteRequest (required):
  Future<void> voteEventPoll(String eventId, EventPollVoteRequest eventPollVoteRequest, { Future<void>? abortTrigger, }) async {
    final response = await voteEventPollWithHttpInfo(eventId, eventPollVoteRequest, abortTrigger: abortTrigger,);
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }
}
