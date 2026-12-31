//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

library openapi.api;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:meta/meta.dart';

part 'api_client.dart';
part 'api_helper.dart';
part 'api_exception.dart';
part 'auth/authentication.dart';
part 'auth/api_key_auth.dart';
part 'auth/oauth.dart';
part 'auth/http_basic_auth.dart';
part 'auth/http_bearer_auth.dart';

part 'api/events_api.dart';
part 'api/health_api.dart';
part 'api/invitations_api.dart';
part 'api/lists_api.dart';
part 'api/onboarding_api.dart';
part 'api/profile_api.dart';
part 'api/purchases_api.dart';
part 'api/reports_api.dart';

part 'model/connection.dart';
part 'model/connection_collection.dart';
part 'model/create_event_poll_request.dart';
part 'model/create_event_request.dart';
part 'model/create_shared_purchase_request.dart';
part 'model/draw_exclusion.dart';
part 'model/draw_exclusion_request.dart';
part 'model/event_collection.dart';
part 'model/event_draw_response.dart';
part 'model/event_poll_collection.dart';
part 'model/event_poll_option.dart';
part 'model/event_poll_response.dart';
part 'model/event_poll_vote_request.dart';
part 'model/event_response.dart';
part 'model/export_connection.dart';
part 'model/export_draw_assignment.dart';
part 'model/export_event.dart';
part 'model/export_event_poll.dart';
part 'model/export_invitation.dart';
part 'model/export_list.dart';
part 'model/export_profile.dart';
part 'model/export_purchase_participant.dart';
part 'model/export_report.dart';
part 'model/export_reservation.dart';
part 'model/export_shared_purchase.dart';
part 'model/export_wish.dart';
part 'model/finalize_event_poll_request.dart';
part 'model/inbound_invitation.dart';
part 'model/invitation_collection.dart';
part 'model/invitation_decision_request.dart';
part 'model/invitation_request.dart';
part 'model/list_collection.dart';
part 'model/list_detail.dart';
part 'model/list_name_request.dart';
part 'model/list_sharing.dart';
part 'model/list_summary.dart';
part 'model/me_response.dart';
part 'model/onboarding_request.dart';
part 'model/onboarding_response.dart';
part 'model/own_reservation.dart';
part 'model/own_reservation_collection.dart';
part 'model/owner_reservation.dart';
part 'model/owner_reservation_collection.dart';
part 'model/personal_data_export.dart';
part 'model/purchase_invitation.dart';
part 'model/purchase_invitation_collection.dart';
part 'model/report_request.dart';
part 'model/reservation_status.dart';
part 'model/reservation_status_collection.dart';
part 'model/set_purchase_participant_request.dart';
part 'model/shared_list_collection.dart';
part 'model/shared_list_summary.dart';
part 'model/shared_purchase_participant_response.dart';
part 'model/shared_purchase_response.dart';
part 'model/sharing_connection.dart';
part 'model/update_currency_request.dart';
part 'model/update_me_request.dart';
part 'model/wish.dart';
part 'model/wish_amount.dart';
part 'model/wish_amount_request.dart';
part 'model/wish_request.dart';


/// An [ApiClient] instance that uses the default values obtained from
/// the OpenAPI specification file.
var defaultApiClient = ApiClient();

const _delimiters = {'csv': ',', 'ssv': ' ', 'tsv': '\t', 'pipes': '|'};
const _dateEpochMarker = 'epoch';
const _deepEquality = DeepCollectionEquality();
final _dateFormatter = DateFormat('yyyy-MM-dd');
final _regList = RegExp(r'^List<(.*)>$');
final _regSet = RegExp(r'^Set<(.*)>$');
final _regMap = RegExp(r'^Map<String,(.*)>$');

bool _isEpochMarker(String? pattern) => pattern == _dateEpochMarker || pattern == '/$_dateEpochMarker/';
