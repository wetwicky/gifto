import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/sharing/reservation_visibility_dialog.dart';
import 'package:gifto/reports/report_button.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:gifto/sharing/reservation_client.dart';
import 'package:gifto/sharing/purchase_dialog.dart';
import 'package:gifto/sharing/sharing_client.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Already-loaded recipient content stays read-only in memory while offline.
class SharedListsScreen extends ConsumerStatefulWidget {
  const SharedListsScreen({this.listId, super.key});
  final String? listId;
  @override
  ConsumerState<SharedListsScreen> createState() => _SharedListsScreenState();
}

class _SharedListsScreenState extends ConsumerState<SharedListsScreen> {
  SharingReply? _reply;
  WishlistDetail? _detail;
  SharingReply? _lastLoadedReply;
  WishlistDetail? _lastLoadedDetail;
  Map<String, SharedReservation> _statuses = {};
  Map<String, SharedReservation> _lastLoadedStatuses = {};
  OwnReservationReply? _own;
  OwnReservationReply? _lastLoadedOwn;
  bool _sharingNeedsVerification = false;
  bool _lastSharingNeedsVerification = false;
  bool _busy = false;
  bool _reserving = false;
  int _generation = 0;
  SignedInUser? _knownUser;
  late final AppLifecycleListener _lifecycle;
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;

  @override
  void initState() {
    super.initState();
    _session = ref.listenManual(signedInUserProvider, (_, next) {
      // Refresh can retain old data while isLoading is true. Neither that data
      // nor a previous AsyncData is authority for the current session.
      if (next.isLoading ||
          next is! AsyncData<SignedInUser?> ||
          next.value == null) {
        _knownUser = null;
        _clear();
        return;
      }
      if (!identical(_knownUser, next.value)) {
        _clear();
        _knownUser = next.value;
        unawaited(_load());
      }
    }, fireImmediately: true);
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_load()));
  }

  @override
  void dispose() {
    _session.close();
    _lifecycle.dispose();
    super.dispose();
  }

  void _clear() {
    if (!mounted) return;
    ++_generation;
    setState(() {
      _reply = null;
      _detail = null;
      _lastLoadedReply = null;
      _lastLoadedDetail = null;
      _busy = false;
      _reserving = false;
      _statuses = {};
      _lastLoadedStatuses = {};
      _own = null;
      _lastLoadedOwn = null;
      _sharingNeedsVerification = false;
      _lastSharingNeedsVerification = false;
    });
  }

  Future<void> _load() async {
    final session = ref.read(signedInUserProvider);
    if (_knownUser == null ||
        session.isLoading ||
        session is! AsyncData<SignedInUser?> ||
        !identical(_knownUser, session.value) ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _reserving = false;
    });
    SharingReply reply;
    WishlistDetail? detail;
    Map<String, SharedReservation> statuses = {};
    OwnReservationReply? own;
    var sharingNeedsVerification = false;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || generation != _generation) return;
      if (widget.listId == null) {
        reply = await ref.read(sharingClientProvider).sharedLists(token);
        if (!mounted || generation != _generation) return;
        if (ref.read(offlineStatusProvider) == OfflineStatus.offline) return;
        own = await ref.read(reservationClientProvider).mine(token);
        if (own.result == ReservationResult.unauthorized) {
          reply = const SharingReply(SharingResult.unauthorized);
        } else if (reply.result == SharingResult.verifyEmail &&
            own.result == ReservationResult.loaded) {
          sharingNeedsVerification = true;
          reply = const SharingReply(SharingResult.loaded);
        }
      } else {
        final outcome = await ref
            .read(wishesClientProvider)
            .getDetail(token, widget.listId!);
        reply = SharingReply(switch (outcome) {
          ListDetailLoaded() => SharingResult.loaded,
          ListDetailNotFound() => SharingResult.gone,
          ListDetailUnauthorized() => SharingResult.unauthorized,
          ListDetailOnboardingRequired() => SharingResult.onboarding,
          _ => SharingResult.failed,
        });
        if (outcome is ListDetailLoaded) {
          if (!mounted || generation != _generation) return;
          if (ref.read(offlineStatusProvider) == OfflineStatus.offline) return;
          final reservations = await ref
              .read(reservationClientProvider)
              .list(token, widget.listId!);
          reply = SharingReply(switch (reservations.result) {
            ReservationResult.loaded => SharingResult.loaded,
            ReservationResult.unauthorized => SharingResult.unauthorized,
            ReservationResult.unavailable => SharingResult.gone,
            _ => SharingResult.failed,
          });
          if (reservations.result == ReservationResult.loaded) {
            detail = outcome.detail;
            statuses = {
              for (final item in reservations.items) item.wishId: item,
            };
          }
        }
      }
    } on Object {
      reply = const SharingReply(SharingResult.failed);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      _reply = reply;
      _detail = detail;
      _statuses = statuses;
      _own = own;
      _sharingNeedsVerification = sharingNeedsVerification;
      if (reply.result == SharingResult.loaded) {
        _lastLoadedReply = reply;
        _lastLoadedDetail = detail;
        _lastLoadedStatuses = Map.of(statuses);
        _lastLoadedOwn = own;
        _lastSharingNeedsVerification = sharingNeedsVerification;
      } else if (reply.result != SharingResult.failed) {
        // A definite online refusal invalidates the offline snapshot too.
        _lastLoadedReply = null;
        _lastLoadedDetail = null;
        _lastLoadedStatuses = {};
        _lastLoadedOwn = null;
        _lastSharingNeedsVerification = false;
      }
    });
    if (reply.result == SharingResult.unauthorized) {
      await signOut(ref);
    } else if (reply.result == SharingResult.onboarding) {
      if (mounted) context.go('/');
    }
  }

  Future<void> _open(String link) async {
    final uri = Uri.tryParse(link);
    var opened = false;
    if (uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty) {
      try {
        opened = await ref.read(openLinkProvider)(uri);
      } on Object {
        opened = false;
      }
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
      );
    }
  }

  Future<void> _reserve(String wishId) async {
    if (_reserving ||
        _busy ||
        widget.listId == null ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = _generation;
    final l10n = AppLocalizations.of(context);
    final visibility = await chooseReservationVisibility(
      context,
      initial: 'nothing',
      creating: true,
    );
    if (!mounted ||
        visibility == null ||
        generation != _generation ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() => _reserving = true);
    ReservationResult result;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || generation != _generation) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _reserving = false);
        return;
      }
      result = await ref
          .read(reservationClientProvider)
          .reserve(token, widget.listId!, wishId, visibility: visibility);
    } on Object {
      result = ReservationResult.failed;
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _reserving = false;
      if (result == ReservationResult.created) {
        _statuses[wishId] = SharedReservation(
          wishId,
          null,
          true,
          null,
          visibility,
        );
        _lastLoadedStatuses = Map.of(_statuses);
      }
    });
    if (result == ReservationResult.unauthorized) {
      await signOut(ref);
      return;
    }
    final message = switch (result) {
      ReservationResult.created => l10n.reservationCreated,
      ReservationResult.conflict => l10n.reserveWishConflict,
      ReservationResult.unavailable => l10n.reserveWishUnavailable,
      _ => l10n.reserveWishFailed,
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    if (result == ReservationResult.unavailable && mounted) await _load();
  }

  Future<void> _changeVisibility(
    String listId,
    String wishId,
    String reservationToken,
    String current,
  ) async {
    if (_reserving ||
        _busy ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = _generation;
    final choice = await chooseReservationVisibility(
      context,
      initial: current,
      creating: false,
    );
    if (!mounted ||
        choice == null ||
        generation != _generation ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() => _reserving = true);
    ReservationResult result;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || generation != _generation) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _reserving = false);
        return;
      }
      result = await ref
          .read(reservationClientProvider)
          .setVisibility(token, listId, wishId, reservationToken, choice);
    } on Object {
      result = ReservationResult.failed;
    }
    if (!mounted || generation != _generation) return;
    setState(() => _reserving = false);
    if (result == ReservationResult.unauthorized) {
      await signOut(ref);
      return;
    }
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == ReservationResult.updated
              ? l10n.visibilityUpdated
              : l10n.visibilityFailed,
        ),
      ),
    );
    await _load();
  }

  Future<void> _cancel(
    String listId,
    String wishId,
    String reservationToken,
  ) async {
    if (_reserving ||
        _busy ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = _generation;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.cancelReservation),
        content: Text(l10n.cancelReservationConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancelAction),
          ),
          TextButton(
            key: const Key('confirmCancelReservation'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.cancelReservation),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        generation != _generation ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() => _reserving = true);
    ReservationResult result;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || generation != _generation) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _reserving = false);
        return;
      }
      result = await ref
          .read(reservationClientProvider)
          .cancel(token, listId, wishId, reservationToken);
    } on Object {
      result = ReservationResult.failed;
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _reserving = false;
      if (result == ReservationResult.cancelled) {
        _statuses.remove(wishId);
        _lastLoadedStatuses = Map.of(_statuses);
        if (_own != null) {
          _own = OwnReservationReply(
            _own!.result,
            _own!.items
                .where((r) => r.listId != listId || r.wishId != wishId)
                .toList(),
          );
          _lastLoadedOwn = _own;
        }
      }
    });
    if (result == ReservationResult.unauthorized) {
      await signOut(ref);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == ReservationResult.cancelled
              ? l10n.cancelReservationSuccess
              : l10n.cancelReservationFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    ref.listen(offlineStatusProvider, (_, next) {
      if (next == OfflineStatus.offline) {
        // Retain only previously delivered content, not an in-flight response.
        ++_generation;
        setState(() {
          _busy = false;
          _reserving = false;
          _reply = _lastLoadedReply;
          _detail = _lastLoadedDetail;
          _statuses = Map.of(_lastLoadedStatuses);
          _own = _lastLoadedOwn;
          _sharingNeedsVerification = _lastSharingNeedsVerification;
        });
      } else if (next == OfflineStatus.online) {
        unawaited(_load());
      }
    });
    final detail = _detail;
    return Scaffold(
      appBar: AppBar(
        title: Text(detail?.name ?? l10n.sharedListsTitle),
        actions: [
          IconButton(
            tooltip: l10n.retryAction,
            onPressed: offline || _busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (offline)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.sharedListsOffline),
            ),
          if (widget.listId != null && detail != null && !_busy)
            Wrap(
              children: [
                ReportButton(
                  targetKind: 'list',
                  targetId: widget.listId!,
                  label: l10n.reportList,
                ),
                ReportButton(
                  targetKind: 'listOwner',
                  targetId: widget.listId!,
                  label: l10n.reportPerson,
                ),
              ],
            ),
          Expanded(
            child: _busy
                ? const Center(child: CircularProgressIndicator())
                : offline && _reply?.result != SharingResult.loaded
                ? const SizedBox.shrink()
                : _reply?.result != SharingResult.loaded
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _reply?.result == SharingResult.gone
                              ? l10n.sharingGone
                              : _reply?.result == SharingResult.verifyEmail
                              ? l10n.sharingVerify
                              : l10n.sharingFailed,
                        ),
                        TextButton(
                          onPressed: _load,
                          child: Text(l10n.retryAction),
                        ),
                        if (_reply?.result == SharingResult.verifyEmail)
                          TextButton(
                            onPressed: () =>
                                context.push(AppRoutes.invitations),
                            child: Text(l10n.invitationsTooltip),
                          ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: detail == null
                          ? [
                              if (_sharingNeedsVerification)
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(l10n.sharingVerify),
                                ),
                              if (_reply!.lists.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(l10n.sharedListsEmpty),
                                ),
                              for (final list in _reply!.lists)
                                ListTile(
                                  key: Key('shared:${list.id}'),
                                  title: Text(list.name),
                                  subtitle: Text(
                                    list.ownerDisplayName?.trim().isNotEmpty ==
                                            true
                                        ? l10n.sharedListOwnerLabel(
                                            list.ownerDisplayName!,
                                          )
                                        : l10n.sharedListOwnerUnnamed,
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: offline
                                      ? null
                                      : () async {
                                          await context.push(
                                            AppRoutes.sharedListPath(list.id),
                                          );
                                          if (mounted) await _load();
                                        },
                                ),
                              if (_own?.result == ReservationResult.loaded &&
                                  _own!.items.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    l10n.myReservations,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                for (final reservation in _own!.items)
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _reply!.lists
                                                  .where(
                                                    (l) =>
                                                        l.id ==
                                                        reservation.listId,
                                                  )
                                                  .map((l) => l.name)
                                                  .firstOrNull ??
                                              l10n.reservationNoAccess,
                                        ),
                                        Text(
                                          '${MaterialLocalizations.of(context).formatFullDate(reservation.createdAt.toLocal())} '
                                          '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(reservation.createdAt.toLocal()))}\n'
                                          '${l10n.reservationReference(reservation.wishId)}',
                                        ),
                                        TextButton(
                                          key: Key(
                                            'purchase:${reservation.wishId}',
                                          ),
                                          onPressed: offline || _reserving
                                              ? null
                                              : () => showDialog<void>(
                                                  context: context,
                                                  builder: (_) =>
                                                      PurchaseDialog(
                                                        reservation:
                                                            reservation,
                                                      ),
                                                ),
                                          child: Text(l10n.purchaseTitle),
                                        ),
                                        TextButton(
                                          key: Key(
                                            'visibility:${reservation.wishId}',
                                          ),
                                          onPressed: offline || _reserving
                                              ? null
                                              : () => _changeVisibility(
                                                  reservation.listId,
                                                  reservation.wishId,
                                                  reservation.token,
                                                  reservation.visibility,
                                                ),
                                          child: Text(l10n.visibilityTitle),
                                        ),
                                        TextButton(
                                          key: Key(
                                            'cancel:${reservation.wishId}',
                                          ),
                                          onPressed: offline || _reserving
                                              ? null
                                              : () => _cancel(
                                                  reservation.listId,
                                                  reservation.wishId,
                                                  reservation.token,
                                                ),
                                          child: Text(l10n.cancelReservation),
                                        ),
                                      ],
                                    ),
                                  ),
                              ] else if (_own != null &&
                                  _own!.result != ReservationResult.loaded)
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(l10n.myReservationsFailed),
                                ),
                            ]
                          : [
                              if (detail.wishes.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(l10n.wishesEmpty),
                                ),
                              for (final wish in detail.wishes)
                                Padding(
                                  key: Key('sharedWish:${wish.id}'),
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Semantics(
                                        header: true,
                                        child: Text(
                                          wish.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      if (wish.notes != null) Text(wish.notes!),
                                      if (_statuses[wish.id] case final status?)
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              status.isMine
                                                  ? l10n.reservedByYou
                                                  : status.displayName
                                                            ?.trim()
                                                            .isNotEmpty ==
                                                        true
                                                  ? l10n.reservedBy(
                                                      status.displayName!,
                                                    )
                                                  : l10n.reservedUnnamed,
                                            ),
                                            if (status.isMine &&
                                                status.token == null)
                                              Text(
                                                l10n.reservationNeedsRefresh,
                                              ),
                                            if (status.isMine &&
                                                status.token != null)
                                              TextButton(
                                                key: Key(
                                                  'visibility:${wish.id}',
                                                ),
                                                onPressed: offline || _reserving
                                                    ? null
                                                    : () => _changeVisibility(
                                                        widget.listId!,
                                                        wish.id,
                                                        status.token!,
                                                        status.visibility ??
                                                            'nothing',
                                                      ),
                                                child: Text(
                                                  l10n.visibilityTitle,
                                                ),
                                              ),
                                            if (status.isMine &&
                                                status.token != null)
                                              TextButton(
                                                key: Key('cancel:${wish.id}'),
                                                onPressed: offline || _reserving
                                                    ? null
                                                    : () => _cancel(
                                                        widget.listId!,
                                                        wish.id,
                                                        status.token!,
                                                      ),
                                                child: Text(
                                                  l10n.cancelReservation,
                                                ),
                                              ),
                                          ],
                                        )
                                      else ...[
                                        Text(l10n.wishAvailable),
                                        TextButton(
                                          key: Key('reserve:${wish.id}'),
                                          onPressed: offline || _reserving
                                              ? null
                                              : () => _reserve(wish.id),
                                          child: Text(l10n.reserveWish),
                                        ),
                                      ],
                                      for (final link in wish.links)
                                        TextButton(
                                          onPressed: offline
                                              ? null
                                              : () => _open(link),
                                          child: Text(link),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
