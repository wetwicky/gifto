import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/reports/report_client.dart';
import 'package:material_ui/material_ui.dart';

class ReportButton extends ConsumerWidget {
  const ReportButton({
    required this.targetKind,
    required this.targetId,
    required this.label,
    super.key,
  });

  final String targetKind;
  final String targetId;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final user = ref.watch(signedInUserProvider).asData?.value;
    return TextButton.icon(
      onPressed: offline || user == null
          ? null
          : () => showDialog<void>(
              context: context,
              builder: (_) => _ReportDialog(
                targetKind: targetKind,
                targetId: targetId,
                label: label,
              ),
            ),
      icon: const Icon(Icons.flag_outlined),
      label: Text(label),
    );
  }
}

class _ReportDialog extends ConsumerStatefulWidget {
  const _ReportDialog({
    required this.targetKind,
    required this.targetId,
    required this.label,
  });
  final String targetKind;
  final String targetId;
  final String label;

  @override
  ConsumerState<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<_ReportDialog> {
  final _reason = TextEditingController();
  late final SignedInUser? _user;
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;
  bool _busy = false;
  bool _failed = false;
  bool _created = false;
  bool _invalidSession = false;

  @override
  void initState() {
    super.initState();
    _user = ref.read(signedInUserProvider).value;
    _session = ref.listenManual(signedInUserProvider, (_, next) {
      if (next is! AsyncData<SignedInUser?> || !identical(next.value, _user)) {
        setState(() {
          _invalidSession = true;
          _busy = false;
          _reason.clear();
        });
      }
    });
  }

  @override
  void dispose() {
    _session.close();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason.text.trim();
    if (_busy ||
        _invalidSession ||
        _user == null ||
        reason.isEmpty ||
        reason.length > 500 ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    ReportResult result;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted || _invalidSession) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _busy = false);
        return;
      }
      result = await ref
          .read(reportClientProvider)
          .submit(token, widget.targetKind, widget.targetId, reason);
    } on Object {
      result = ReportResult.failed;
    }
    if (!mounted || _invalidSession) return;
    if (result == ReportResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() {
      _busy = false;
      _created = result == ReportResult.created;
      _failed = !_created;
      if (_created) _reason.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    return AlertDialog(
      title: Text(widget.label),
      content: SingleChildScrollView(
        child: _invalidSession
            ? Text(l10n.reportSessionChanged)
            : _created
            ? Text(l10n.reportSuccess)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    key: const Key('reportReason'),
                    controller: _reason,
                    maxLength: 500,
                    minLines: 2,
                    maxLines: 4,
                    enabled: !_busy,
                    decoration: InputDecoration(labelText: l10n.reportReason),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (offline) Text(l10n.reportOffline),
                  if (_failed) Text(l10n.reportFailed),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.reportClose),
        ),
        if (!_created && !_invalidSession)
          FilledButton(
            key: const Key('submitReport'),
            onPressed:
                _busy ||
                    offline ||
                    _user == null ||
                    _reason.text.trim().isEmpty ||
                    _reason.text.trim().length > 500
                ? null
                : _submit,
            child: Text(l10n.reportSubmit),
          ),
      ],
    );
  }
}
