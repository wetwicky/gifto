import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/sharing/purchase_invitations_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class PurchaseInvitationsView extends ConsumerStatefulWidget {
  const PurchaseInvitationsView({super.key});
  @override
  ConsumerState<PurchaseInvitationsView> createState() =>
      _PurchaseInvitationsViewState();
}

class _PurchaseInvitationsViewState
    extends ConsumerState<PurchaseInvitationsView> {
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;
  late final ProviderSubscription<OfflineStatus> _network;
  late final AppLifecycleListener _lifecycle;
  SignedInUser? _user;
  PurchaseInvitationsReply? _reply;
  bool _busy = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _session = ref.listenManual(signedInUserProvider, (_, next) {
      final user = !next.isLoading && next is AsyncData<SignedInUser?>
          ? next.value
          : null;
      if (!identical(user, _user) || user == null) {
        _user = user;
        _clear();
        if (user != null) unawaited(_load());
      }
    }, fireImmediately: true);
    _network = ref.listenManual(offlineStatusProvider, (previous, next) {
      if (next == OfflineStatus.offline) {
        _clear();
      } else if (previous == OfflineStatus.offline) {
        unawaited(_load());
      }
    });
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_load()));
  }

  @override
  void dispose() {
    _session.close();
    _network.close();
    _lifecycle.dispose();
    super.dispose();
  }

  void _clear() {
    _generation++;
    setState(() {
      _busy = false;
      _reply = null;
    });
  }

  bool _current(int generation) =>
      mounted &&
      _user != null &&
      generation == _generation &&
      ref.read(offlineStatusProvider) == OfflineStatus.online;

  Future<void> _load() async {
    if (_user == null ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _reply = null;
    });
    PurchaseInvitationsReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!_current(generation)) return;
      reply = await ref.read(purchaseInvitationsClientProvider).get(token);
    } on Object {
      reply = const PurchaseInvitationsReply(PurchaseInvitationsResult.failed);
    }
    if (!_current(generation)) return;
    if (reply.result == PurchaseInvitationsResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _busy = false;
      _reply = reply;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (offline)
          Text(l10n.purchaseInvitationsOffline)
        else if (_busy)
          const LinearProgressIndicator()
        else if (_reply?.result == PurchaseInvitationsResult.loaded) ...[
          if (_reply!.items.isEmpty) Text(l10n.purchaseInvitationsEmpty),
          for (final item in _reply!.items)
            ListTile(
              key: Key('purchaseInvitation-${item.id}'),
              title: Text(
                item.inviter?.trim().isNotEmpty == true
                    ? item.inviter!
                    : l10n.connectionUnnamed,
              ),
              subtitle: Text(
                '${formatWishAmount(item.amount, french: locale.languageCode == 'fr')} ${item.currency}'
                ' · ${DateFormat.yMMMd(locale.toString()).format(item.createdAt.toLocal())}',
              ),
            ),
          if (_reply!.items.isNotEmpty) Text(l10n.purchaseInvitationsHint),
        ] else if (_user != null)
          Text(l10n.purchaseInvitationsFailed),
        TextButton(
          key: const Key('refreshPurchaseInvitations'),
          onPressed: offline || _busy || _user == null ? null : _load,
          child: Text(l10n.retryAction),
        ),
      ],
    );
  }
}
