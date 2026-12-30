import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:gifto/reports/report_button.dart';
import 'package:gifto/sharing/sharing_client.dart';
import 'package:gifto/wishes/list_detail.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Only session-local settings; every successful mutation reloads authority.
class SharingScreen extends ConsumerStatefulWidget {
  const SharingScreen({required this.listId, super.key});
  final String listId;
  @override
  ConsumerState<SharingScreen> createState() => _SharingScreenState();
}

class _SharingScreenState extends ConsumerState<SharingScreen> {
  SharingReply? _reply;
  bool _busy = false;
  int _generation = 0;
  late final AppLifecycleListener _lifecycle;
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;

  bool get _offline => ref.read(offlineStatusProvider) == OfflineStatus.offline;

  @override
  void initState() {
    super.initState();
    _session = ref.listenManual(signedInUserProvider, (previous, next) {
      if ((previous is AsyncData<SignedInUser?> &&
              next is AsyncData<SignedInUser?> &&
              !identical(previous.value, next.value)) ||
          next is AsyncError<SignedInUser?>) {
        ++_generation;
        setState(() {
          _reply = null;
          _busy = false;
        });
        if (next is AsyncData<SignedInUser?> && next.value != null) {
          unawaited(_load());
        }
      }
    });
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_load()));
    unawaited(_load());
  }

  @override
  void dispose() {
    _session.close();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_offline || _busy) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _reply = null;
    });
    SharingReply reply;
    try {
      reply = await ref
          .read(sharingClientProvider)
          .settings(
            await ref.read(authGatewayProvider).freshIdToken(),
            widget.listId,
          );
    } on Object {
      reply = const SharingReply(SharingResult.failed);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      _reply = reply;
    });
    await _handle(reply.result);
  }

  Future<void> _handle(SharingResult result) async {
    if (result == SharingResult.unauthorized) {
      await signOut(ref);
    } else if (result == SharingResult.onboarding) {
      context.go('/');
    }
  }

  Future<void> _change(ShareTarget target, bool share) async {
    if (_offline || _busy || _reply?.etag == null) return;
    final etag = _reply!.etag!;
    final generation = ++_generation;
    setState(() => _busy = true);
    SharingReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || generation != _generation) return;
      if (_offline) {
        setState(() => _busy = false);
        return;
      }
      reply = await ref
          .read(sharingClientProvider)
          .change(token, widget.listId, target.id, etag, share: share);
    } on Object {
      reply = const SharingReply(SharingResult.failed);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      _reply = null;
    });
    ref.invalidate(listDetailProvider(widget.listId));
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            reply.result == SharingResult.changed
                ? (share ? l10n.sharingGranted : l10n.sharingRevoked)
                : reply.result == SharingResult.conflict
                ? l10n.sharingConflict
                : l10n.sharingFailed,
          ),
        ),
      );
    await _handle(reply.result);
    if (mounted && reply.result != SharingResult.unauthorized) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    ref.listen(offlineStatusProvider, (_, next) {
      if (next == OfflineStatus.online) unawaited(_load());
    });
    final reply = _reply;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.sharingTitle)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.sharingExplanation),
          ),
          if (offline)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.sharingOffline),
            ),
          if (_busy) const LinearProgressIndicator(),
          if (reply?.result == SharingResult.loaded) ...[
            if (reply!.targets.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.sharingNoConnections),
              ),
            for (final target in reply.targets)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    key: Key('share:${target.id}'),
                    title: Text(
                      target.displayName?.trim().isNotEmpty == true
                          ? target.displayName!
                          : l10n.sharingUnnamed,
                    ),
                    subtitle: Text(
                      target.shared ? l10n.sharingAllowed : l10n.sharingPrivate,
                    ),
                    value: target.shared,
                    onChanged: offline || _busy
                        ? null
                        : (value) => _change(target, value),
                  ),
                  ReportButton(
                    targetKind: 'connection',
                    targetId: target.id,
                    label: l10n.reportPerson,
                  ),
                ],
              ),
          ] else if (!_busy && !offline) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                reply?.result == SharingResult.verifyEmail
                    ? l10n.sharingVerify
                    : reply?.result == SharingResult.gone
                    ? l10n.sharingGone
                    : l10n.sharingFailed,
              ),
            ),
            TextButton(onPressed: _load, child: Text(l10n.retryAction)),
            if (reply?.result == SharingResult.verifyEmail)
              TextButton(
                onPressed: () => context.push(AppRoutes.invitations),
                child: Text(l10n.invitationsTooltip),
              ),
          ],
        ],
      ),
    );
  }
}
