import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/invitations/connections_client.dart';
import 'package:material_ui/material_ui.dart';

class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;
  ConnectionsReply? _reply;
  ConnectionsResult? _message;
  bool _busy = false;
  int _sessionVersion = 0;

  @override
  void initState() {
    super.initState();
    _session = ref.listenManual(signedInUserProvider, (previous, next) {
      if (previous is AsyncData<SignedInUser?> &&
          next is AsyncData<SignedInUser?> &&
          !identical(previous.value, next.value)) {
        _sessionVersion++;
        setState(() {
          _reply = null;
          _message = null;
          _busy = false;
        });
        if (next.value != null) unawaited(_load());
      }
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _session.close();
    super.dispose();
  }

  Future<void> _load() async {
    if (_busy) return;
    final version = _sessionVersion;
    setState(() {
      _busy = true;
      _reply = null;
    });
    ConnectionsReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || version != _sessionVersion) return;
      reply = await ref.read(connectionsClientProvider).get(token);
    } on Object {
      reply = const ConnectionsReply(ConnectionsResult.failed);
    }
    if (!mounted || version != _sessionVersion) return;
    if (reply.result == ConnectionsResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _reply = reply;
      _busy = false;
    });
  }

  Future<void> _remove(ConnectionItem connection) async {
    if (_busy || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final version = _sessionVersion;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.connectionRemoveTitle),
        content: Text(l10n.connectionRemoveExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancelAction),
          ),
          FilledButton(
            key: const Key('confirmRemoveConnection'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.connectionRemove),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        version != _sessionVersion ||
        _busy ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    ConnectionsReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || version != _sessionVersion) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _busy = false);
        return;
      }
      reply = await ref
          .read(connectionsClientProvider)
          .remove(token, connection);
    } on Object {
      reply = const ConnectionsReply(ConnectionsResult.failed);
    }
    if (!mounted || version != _sessionVersion) return;
    if (reply.result == ConnectionsResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _busy = false;
      _message = reply.result;
    });
    if (reply.result == ConnectionsResult.removed ||
        reply.result == ConnectionsResult.unavailable) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.connectionsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_busy && _reply == null)
            const Center(child: CircularProgressIndicator()),
          if (_message == ConnectionsResult.removed)
            Text(l10n.connectionRemoved),
          if (_message == ConnectionsResult.unavailable)
            Text(l10n.connectionUnavailable),
          if (_message == ConnectionsResult.failed ||
              _reply?.result == ConnectionsResult.failed)
            Text(l10n.connectionFailed),
          if (_reply?.result == ConnectionsResult.loaded) ...[
            if (_reply!.items.isEmpty) Text(l10n.connectionsEmpty),
            for (final connection in _reply!.items)
              ListTile(
                title: Text(
                  connection.displayName?.trim().isNotEmpty == true
                      ? connection.displayName!
                      : l10n.connectionUnnamed,
                ),
                trailing: TextButton(
                  key: Key('removeConnection-${connection.id}'),
                  onPressed: _busy || offline
                      ? null
                      : () => _remove(connection),
                  child: Text(l10n.connectionRemove),
                ),
              ),
          ],
          TextButton(
            key: const Key('refreshConnections'),
            onPressed: _busy || offline ? null : _load,
            child: Text(l10n.retryAction),
          ),
        ],
      ),
    );
  }
}
