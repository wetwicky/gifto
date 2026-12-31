import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/invitations/connections_screen.dart';
import 'package:gifto/invitations/invitations_client.dart';
import 'package:gifto/reports/report_button.dart';
import 'package:gifto/sharing/purchase_invitations_view.dart';
import 'package:material_ui/material_ui.dart';

class InvitationsScreen extends ConsumerStatefulWidget {
  const InvitationsScreen({super.key});

  @override
  ConsumerState<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends ConsumerState<InvitationsScreen> {
  final _email = TextEditingController();
  InvitationReply? _reply;
  InvitationResult? _message;
  bool _busy = false;
  bool _verificationBusy = false;
  bool _verificationSent = false;
  bool _verificationNotReady = false;
  bool _verificationFailed = false;
  Timer? _resendCooldown;
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;
  int _sessionVersion = 0;

  @override
  void initState() {
    super.initState();
    _session = ref.listenManual(signedInUserProvider, (previous, next) {
      if (previous is AsyncData<SignedInUser?> &&
          next is AsyncData<SignedInUser?> &&
          !identical(previous.value, next.value)) {
        _sessionVersion++;
        _resendCooldown?.cancel();
        setState(() {
          _reply = null;
          _message = null;
          _busy = false;
          _verificationBusy = false;
          _verificationSent = false;
          _verificationNotReady = false;
          _verificationFailed = false;
          _resendCooldown = null;
          _email.clear();
        });
        if (next.value != null) unawaited(_load());
      }
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _session.close();
    _resendCooldown?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_busy) return;
    final sessionVersion = _sessionVersion;
    setState(() {
      _busy = true;
      // Never retain one account's invitation data after a failed reload.
      _reply = null;
    });
    InvitationReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      reply = await ref.read(invitationsClientProvider).get(token);
    } on Object {
      reply = const InvitationReply(InvitationResult.failed);
    }
    if (!mounted || sessionVersion != _sessionVersion) return;
    if (reply.result == InvitationResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _reply = reply;
      _busy = false;
    });
  }

  Future<void> _send() async {
    if (_busy || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final sessionVersion = _sessionVersion;
    setState(() {
      _busy = true;
      _message = null;
    });
    InvitationReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || sessionVersion != _sessionVersion) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _busy = false);
        return;
      }
      reply = await ref
          .read(invitationsClientProvider)
          .send(token, _email.text);
    } on Object {
      reply = const InvitationReply(InvitationResult.failed);
    }
    if (!mounted || sessionVersion != _sessionVersion) return;
    if (reply.result == InvitationResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _busy = false;
      _message = reply.result;
      if (reply.result == InvitationResult.verifyEmail) {
        _reply = reply;
      }
      if (reply.result == InvitationResult.created) {
        _email.clear();
      }
    });
  }

  Future<void> _decide(
    IncomingInvitation invitation, {
    required bool accept,
  }) async {
    if (_busy || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final sessionVersion = _sessionVersion;
    setState(() {
      _busy = true;
      _message = null;
    });
    InvitationReply reply;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || sessionVersion != _sessionVersion) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _busy = false);
        return;
      }
      reply = await ref
          .read(invitationsClientProvider)
          .decide(token, invitation, accept: accept);
    } on Object {
      reply = const InvitationReply(InvitationResult.failed);
    }
    if (!mounted || sessionVersion != _sessionVersion) return;
    if (reply.result == InvitationResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _busy = false;
      _message = reply.result;
      if (reply.result == InvitationResult.verifyEmail) _reply = reply;
    });
    if (reply.result == InvitationResult.accepted ||
        reply.result == InvitationResult.declined ||
        reply.result == InvitationResult.unavailable) {
      await _load();
    }
  }

  Future<void> _resend() async {
    if (_verificationBusy || _resendCooldown != null) return;
    final sessionVersion = _sessionVersion;
    setState(() {
      _verificationBusy = true;
      _verificationFailed = false;
    });
    try {
      await ref.read(authGatewayProvider).resendVerificationEmail();
      if (!mounted || sessionVersion != _sessionVersion) return;
      setState(() {
        _verificationSent = true;
        _resendCooldown = Timer(const Duration(seconds: 60), () {
          if (mounted) setState(() => _resendCooldown = null);
        });
      });
    } on Object {
      if (mounted && sessionVersion == _sessionVersion) {
        setState(() => _verificationFailed = true);
      }
    } finally {
      if (mounted && sessionVersion == _sessionVersion) {
        setState(() => _verificationBusy = false);
      }
    }
  }

  Future<void> _checkVerification() async {
    if (_verificationBusy) return;
    final sessionVersion = _sessionVersion;
    setState(() {
      _verificationBusy = true;
      _verificationFailed = false;
      _verificationNotReady = false;
    });
    try {
      final verified = await ref
          .read(authGatewayProvider)
          .reloadEmailVerified();
      if (!mounted || sessionVersion != _sessionVersion) return;
      if (verified) {
        await _load();
      } else {
        setState(() => _verificationNotReady = true);
      }
    } on Object {
      if (mounted && sessionVersion == _sessionVersion) {
        setState(() => _verificationFailed = true);
      }
    } finally {
      if (mounted && sessionVersion == _sessionVersion) {
        setState(() => _verificationBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final verify = _reply?.result == InvitationResult.verifyEmail;
    final hasEmail = session.value?.email?.trim().isNotEmpty ?? false;
    final message = switch (_message) {
      InvitationResult.created => l10n.inviteSent,
      InvitationResult.pending => l10n.invitePending,
      InvitationResult.connected => l10n.inviteConnected,
      InvitationResult.invalid => l10n.inviteInvalid,
      InvitationResult.accepted => l10n.inviteAccepted,
      InvitationResult.declined => l10n.inviteDeclined,
      InvitationResult.unavailable => l10n.inviteUnavailable,
      InvitationResult.failed => l10n.inviteFailed,
      _ => null,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.invitationsTitle),
        actions: [
          IconButton(
            key: const Key('purchaseInvitationsButton'),
            tooltip: l10n.purchaseInvitationsTitle,
            icon: const Icon(Icons.card_giftcard),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(l10n.purchaseInvitationsTitle)),
                  body: ListView(
                    padding: const EdgeInsets.all(24),
                    children: const [PurchaseInvitationsView()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_busy && _reply == null)
            const Center(child: CircularProgressIndicator()),
          if (verify) ...[
            Text(hasEmail ? l10n.inviteVerifyRequired : l10n.inviteNoEmail),
            if (hasEmail) ...[
              OutlinedButton(
                key: const Key('resendInviteVerification'),
                onPressed:
                    offline || _verificationBusy || _resendCooldown != null
                    ? null
                    : _resend,
                child: Text(l10n.resendVerification),
              ),
              TextButton(
                key: const Key('checkInviteVerification'),
                onPressed: offline || _verificationBusy
                    ? null
                    : _checkVerification,
                child: Text(l10n.inviteCheckVerification),
              ),
            ],
            if (_verificationSent) Text(l10n.inviteVerificationSent),
            if (_verificationNotReady) Text(l10n.inviteVerificationNotReady),
            if (_verificationFailed) Text(l10n.inviteVerificationFailed),
          ] else if (_reply?.result == InvitationResult.loaded) ...[
            OutlinedButton(
              key: const Key('manageConnections'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ConnectionsScreen(),
                ),
              ),
              child: Text(l10n.connectionsTitle),
            ),
            TextField(
              key: const Key('inviteEmail'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: l10n.inviteEmail),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('sendInvitation'),
              onPressed: _busy || offline ? null : _send,
              child: Text(l10n.inviteSend),
            ),
            if (message != null) Text(message),
            const SizedBox(height: 24),
            Text(
              l10n.invitationsIncoming,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_reply!.senders.isEmpty) Text(l10n.invitationsEmpty),
            for (final invitation in _reply!.invitations)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(title: Text(invitation.displayName)),
                  if (invitation.invitationId?.isNotEmpty ?? false)
                    Wrap(
                      spacing: 8,
                      children: [
                        ReportButton(
                          targetKind: 'inviter',
                          targetId: invitation.invitationId!,
                          label: l10n.reportPerson,
                        ),
                        FilledButton(
                          key: Key(
                            'acceptInvitation-${invitation.invitationId}',
                          ),
                          onPressed:
                              _busy ||
                                  offline ||
                                  invitation.invitationId == null
                              ? null
                              : () => _decide(invitation, accept: true),
                          child: Text(l10n.inviteAccept),
                        ),
                        OutlinedButton(
                          key: Key(
                            'declineInvitation-${invitation.invitationId}',
                          ),
                          onPressed:
                              _busy ||
                                  offline ||
                                  invitation.invitationId == null
                              ? null
                              : () => _decide(invitation, accept: false),
                          child: Text(l10n.inviteDecline),
                        ),
                      ],
                    ),
                ],
              ),
            TextButton(
              key: const Key('refreshInvitations'),
              onPressed: _busy || offline ? null : _load,
              child: Text(l10n.retryAction),
            ),
          ] else if (!_busy) ...[
            Text(l10n.inviteFailed),
            TextButton(
              onPressed: offline ? null : _load,
              child: Text(l10n.retryAction),
            ),
          ],
        ],
      ),
    );
  }
}
