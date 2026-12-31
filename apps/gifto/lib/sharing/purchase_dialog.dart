import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/invitations/connections_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/sharing/purchase_client.dart';
import 'package:gifto/sharing/reservation_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:material_ui/material_ui.dart';

class PurchaseDialog extends ConsumerStatefulWidget {
  const PurchaseDialog({required this.reservation, super.key});
  final OwnReservation reservation;

  @override
  ConsumerState<PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends ConsumerState<PurchaseDialog> {
  late final SignedInUser? _user;
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;
  late final ProviderSubscription<OfflineStatus> _network;
  final _currency = TextEditingController();
  MeProfile? _profile;
  List<ConnectionItem> _connections = [];
  Purchase? _purchase;
  String? _selected;
  String? _error;
  bool _missing = false;
  bool _busy = false;
  bool _invalidSession = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    final session = ref.read(signedInUserProvider);
    _user = !session.isLoading ? session.asData?.value : null;
    _invalidSession = _user == null;
    _session = ref.listenManual(signedInUserProvider, (_, next) {
      if (next.isLoading ||
          next is! AsyncData<SignedInUser?> ||
          !identical(next.value, _user)) {
        _invalidate(sessionChanged: true);
      }
    });
    _network = ref.listenManual(offlineStatusProvider, (_, next) {
      if (next == OfflineStatus.offline) {
        _invalidate();
      } else if (next == OfflineStatus.online && !_invalidSession) {
        unawaited(_load());
      }
    });
    if (!_invalidSession) unawaited(_load());
  }

  void _invalidate({bool sessionChanged = false}) {
    ++_generation;
    if (!mounted) return;
    setState(() {
      _invalidSession |= sessionChanged;
      _busy = false;
      _profile = null;
      _purchase = null;
      _connections = [];
      _selected = null;
      _missing = false;
      _error = null;
      _currency.clear();
    });
  }

  bool _active(int generation) =>
      mounted &&
      !_invalidSession &&
      generation == _generation &&
      ref.read(offlineStatusProvider) != OfflineStatus.offline;

  @override
  void dispose() {
    _session.close();
    _network.close();
    _currency.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_busy ||
        _invalidSession ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _missing = false;
      _purchase = null;
      _selected = null;
    });
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!_active(generation)) return;
      final me = await ref.read(meClientProvider).get(token);
      if (!_active(generation)) return;
      final connections = await ref.read(connectionsClientProvider).get(token);
      if (!_active(generation)) return;
      final reservation = widget.reservation;
      final reply = await ref
          .read(purchaseClientProvider)
          .get(
            token,
            reservation.listId,
            reservation.wishId,
            reservation.token,
          );
      if (!_active(generation)) return;
      if (me is MeLoadUnauthorized ||
          connections.result == ConnectionsResult.unauthorized ||
          reply.result == PurchaseResult.unauthorized) {
        await signOut(ref);
        return;
      }
      if (me is! MeLoaded || connections.result != ConnectionsResult.loaded) {
        setState(() {
          _busy = false;
          _error = AppLocalizations.of(context).purchaseFailed;
        });
        return;
      }
      setState(() {
        _profile = me.profile;
        _connections = connections.items;
        _busy = false;
        _missing = reply.result == PurchaseResult.missing;
        _purchase = reply.purchase;
        if (reply.result != PurchaseResult.loaded && !_missing) {
          _error = _message(reply.result);
        }
      });
    } on Object {
      if (!_active(generation)) return;
      setState(() {
        _busy = false;
        _error = AppLocalizations.of(context).purchaseFailed;
      });
    }
  }

  String _message(PurchaseResult result) {
    final l10n = AppLocalizations.of(context);
    return switch (result) {
      PurchaseResult.invalid => l10n.purchaseInvalid,
      PurchaseResult.conflict => l10n.purchaseConflict,
      PurchaseResult.missing => l10n.purchaseUnavailable,
      _ => l10n.purchaseFailed,
    };
  }

  Future<void> _change(Future<PurchaseReply> Function(String) action) async {
    if (_busy ||
        _invalidSession ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    PurchaseReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!_active(generation)) return;
      reply = await action(token);
    } on Object {
      reply = const PurchaseReply(PurchaseResult.failed);
    }
    if (!_active(generation)) return;
    if (reply.result == PurchaseResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _busy = false;
      if (reply.result == PurchaseResult.loaded && reply.purchase != null) {
        _purchase = reply.purchase;
        _missing = false;
        _selected = null;
      } else {
        _error = _message(reply.result);
        if (reply.result == PurchaseResult.conflict ||
            reply.result == PurchaseResult.missing) {
          _purchase = null;
          _missing = false;
        }
      }
    });
  }

  Future<void> _create() async {
    final currency = _currency.text.trim().toUpperCase();
    if (currency.isNotEmpty && !RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      setState(() => _error = AppLocalizations.of(context).purchaseInvalid);
      return;
    }
    final r = widget.reservation;
    await _change(
      (token) => ref
          .read(purchaseClientProvider)
          .create(
            token,
            r.listId,
            r.wishId,
            r.token,
            currency.isEmpty ? null : currency,
          ),
    );
  }

  Future<void> _editAmount(String id, [int? current]) async {
    final french = Localizations.localeOf(context).languageCode == 'fr';
    final generation = _generation;
    final amount = await showDialog<int>(
      context: context,
      builder: (context) => _AmountDialog(
        initial: current == null
            ? ''
            : formatWishAmount(current, french: french),
        user: _user,
      ),
    );
    if (amount == null || !_active(generation) || _purchase?.settled != false) {
      return;
    }
    final r = widget.reservation;
    await _change(
      (token) => ref
          .read(purchaseClientProvider)
          .setParticipant(token, r.listId, r.wishId, r.token, id, amount),
    );
  }

  String _name(String id, AppLocalizations l10n) {
    if (id == _profile?.id) return l10n.purchaseSelf;
    final match = _connections.where((c) => c.id == id).firstOrNull;
    return match?.displayName?.trim().isNotEmpty == true
        ? match!.displayName!
        : id;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final purchase = _purchase;
    final available =
        <String>{
              if (_profile != null) _profile!.id,
              ..._connections.map((c) => c.id),
            }
            .where(
              (id) =>
                  purchase?.participants.every((p) => p.userId != id) ?? false,
            )
            .toList();
    return AlertDialog(
      title: Text(l10n.purchaseTitle),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_invalidSession)
                Text(l10n.purchaseSessionChanged)
              else if (offline)
                Text(l10n.purchaseOffline)
              else ...[
                if (_busy) const LinearProgressIndicator(),
                if (_error != null) Text(_error!),
                if (!_busy && _purchase == null && !_missing)
                  TextButton(onPressed: _load, child: Text(l10n.retryAction)),
                if (_missing) ...[
                  Text(l10n.purchaseCurrencyHint),
                  TextField(
                    key: const Key('purchaseCurrency'),
                    controller: _currency,
                    enabled: !_busy,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(labelText: l10n.currencyTitle),
                  ),
                  FilledButton(
                    key: const Key('createPurchase'),
                    onPressed: _busy ? null : _create,
                    child: Text(l10n.purchaseCreate),
                  ),
                ],
                if (purchase != null) ...[
                  Text(
                    purchase.currency,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(l10n.purchaseInvitationHint),
                  if (purchase.settled) Text(l10n.purchaseSettled),
                  for (final participant in purchase.participants)
                    ListTile(
                      title: Text(_name(participant.userId, l10n)),
                      subtitle: Text(
                        '${formatWishAmount(participant.amountTenThousandths, french: Localizations.localeOf(context).languageCode == 'fr')} ${purchase.currency}',
                      ),
                      trailing: Wrap(
                        children: [
                          IconButton(
                            tooltip: l10n.purchaseEdit,
                            onPressed: _busy || purchase.settled
                                ? null
                                : () => _editAmount(
                                    participant.userId,
                                    participant.amountTenThousandths,
                                  ),
                            icon: const Icon(Icons.edit),
                          ),
                          IconButton(
                            tooltip: l10n.purchaseRemove,
                            onPressed: _busy || purchase.settled
                                ? null
                                : () {
                                    final r = widget.reservation;
                                    _change(
                                      (token) => ref
                                          .read(purchaseClientProvider)
                                          .removeParticipant(
                                            token,
                                            r.listId,
                                            r.wishId,
                                            r.token,
                                            participant.userId,
                                          ),
                                    );
                                  },
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  if (!purchase.settled && available.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      key: const Key('purchaseParticipant'),
                      isExpanded: true,
                      initialValue: available.contains(_selected)
                          ? _selected
                          : null,
                      decoration: InputDecoration(
                        labelText: l10n.purchaseParticipant,
                      ),
                      items: [
                        for (final id in available)
                          DropdownMenuItem(
                            value: id,
                            child: Text(
                              _name(id, l10n),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _selected = value),
                    ),
                    TextButton(
                      key: const Key('addPurchaseParticipant'),
                      onPressed: _busy || _selected == null
                          ? null
                          : () => _editAmount(_selected!),
                      child: Text(l10n.purchaseAdd),
                    ),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.reportClose),
        ),
      ],
    );
  }
}

class _AmountDialog extends ConsumerStatefulWidget {
  const _AmountDialog({required this.initial, required this.user});
  final String initial;
  final SignedInUser? user;
  @override
  ConsumerState<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends ConsumerState<_AmountDialog> {
  late final TextEditingController _controller;
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;
  late final ProviderSubscription<OfflineStatus> _network;
  bool _invalid = false;
  bool _sessionChanged = false;
  bool _disconnected = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
    _session = ref.listenManual(signedInUserProvider, (_, next) {
      if (next.isLoading ||
          next is! AsyncData<SignedInUser?> ||
          !identical(next.value, widget.user)) {
        _controller.clear();
        setState(() => _sessionChanged = true);
      }
    });
    _network = ref.listenManual(offlineStatusProvider, (_, next) {
      if (next == OfflineStatus.offline) {
        _controller.clear();
        setState(() => _disconnected = true);
      }
    });
  }

  @override
  void dispose() {
    _session.close();
    _network.close();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    final sessionChanged =
        _sessionChanged ||
        session.isLoading ||
        session is! AsyncData<SignedInUser?> ||
        !identical(session.value, widget.user);
    final offline =
        _disconnected ||
        ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    return AlertDialog(
      title: Text(l10n.purchaseAmount),
      content: sessionChanged
          ? Text(l10n.purchaseSessionChanged)
          : offline
          ? Text(l10n.purchaseOffline)
          : TextField(
              key: const Key('purchaseAmount'),
              controller: _controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.purchaseAmount,
                errorText: _invalid ? l10n.purchaseAmountInvalid : null,
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelAction),
        ),
        if (!sessionChanged && !offline)
          FilledButton(
            key: const Key('savePurchaseAmount'),
            onPressed: () {
              final amount = parseWishAmount(_controller.text);
              if (amount == null) {
                setState(() => _invalid = true);
              } else {
                Navigator.pop(context, amount);
              }
            },
            child: Text(l10n.saveAction),
          ),
      ],
    );
  }
}
