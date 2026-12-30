import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/lists/list_name_rules.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/lists/my_lists.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Create-list ([listId] null) and rename-list ([listId] non-null) form.
/// Used for /lists/new and /lists/:listId/rename.
class ListNameScreen extends ConsumerStatefulWidget {
  const ListNameScreen({this.listId, super.key});

  final String? listId;

  @override
  ConsumerState<ListNameScreen> createState() => _ListNameScreenState();
}

class _ListNameScreenState extends ConsumerState<ListNameScreen> {
  final _controller = TextEditingController();
  bool _prefilled = false;
  bool _saving = false;
  String? _error;

  bool get _renaming => widget.listId != null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Wishlist? _find(ListsState? state) {
    if (state is! ListsReady) {
      return null;
    }
    for (final list in state.lists) {
      if (list.id == widget.listId) {
        return list;
      }
    }
    return null;
  }

  String _messageFor(AppLocalizations l10n, ListNameCheck check) =>
      switch (check) {
        ListNameRequired() => l10n.listNameRequired,
        ListNameTooLong() => l10n.listNameTooLong,
        ListNameInvalidCharacters() => l10n.listNameInvalidCharacters,
        ListNameValid() => '',
      };

  String _messageForReason(AppLocalizations l10n, String? reason) =>
      switch (reason) {
        'required' || 'empty' => l10n.listNameRequired,
        'too_long' => l10n.listNameTooLong,
        'invalid_characters' => l10n.listNameInvalidCharacters,
        _ => l10n.listSaveFailed,
      };

  void _leave(String? message) {
    final messenger = ScaffoldMessenger.of(context);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _submit() async {
    if (_saving || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final check = checkListName(_controller.text);
    if (check is! ListNameValid) {
      setState(() => _error = _messageFor(l10n, check));
      return;
    }
    final current = _renaming ? _find(ref.read(myListsProvider).value) : null;
    if (_renaming && current == null) {
      context.go('/');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final client = ref.read(listsClientProvider);
    ListWriteOutcome outcome;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _saving = false);
        return;
      }
      outcome = current == null
          ? await client.create(token, name: check.value)
          : await client.rename(
              token,
              current.id,
              ifMatch: current.etag,
              name: check.value,
            );
    } on Object {
      outcome = const ListWriteFailed();
    }
    if (!mounted) {
      return;
    }
    final lists = ref.read(myListsProvider.notifier);
    switch (outcome) {
      case ListWritten(:final list):
        if (current == null) {
          lists.created(list);
          _leave(l10n.listCreated);
        } else {
          lists.renamed(list);
          _leave(l10n.listRenamed);
        }
      case ListWriteInvalid(:final reason):
        setState(() {
          _saving = false;
          _error = _messageForReason(l10n, reason);
        });
      case ListWriteLimitReached():
        await lists.refreshed();
        if (mounted) {
          setState(() {
            _saving = false;
            _error = l10n.listLimitReached;
          });
        }
      case ListWriteConflict():
        final reloaded = await lists.refreshed();
        if (!mounted) {
          return;
        }
        if (reloaded is ListsSignedOut) {
          await signOut(ref);
          return;
        }
        final fresh = _find(reloaded);
        if (fresh == null) {
          _leave(l10n.listGone);
          return;
        }
        setState(() {
          _saving = false;
          _controller.text = fresh.name;
          _error = l10n.listRenameConflict;
        });
      case ListWriteNotFound():
        await lists.refreshed();
        if (mounted) {
          _leave(l10n.listGone);
        }
      case ListWriteOnboardingRequired():
        await ref.read(meProfileProvider.notifier).reload();
        if (mounted) {
          context.go('/');
        }
      case ListWriteUnauthorized():
        await signOut(ref);
      case ListWriteFailed():
        setState(() {
          _saving = false;
          _error = l10n.listSaveFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(signedInUserProvider);
    if (session is AsyncData<SignedInUser?> && session.value == null ||
        session is AsyncError<SignedInUser?>) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/');
        }
      });
    }
    final lists = ref.watch(myListsProvider);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final list = _renaming ? _find(lists.value) : null;
    final loading = lists is AsyncLoading<ListsState> && !lists.hasValue;
    if (_renaming && list == null && !loading && !_saving) {
      // Deep link after a reload on the web, or a list that is gone.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/');
        }
      });
    }
    if (!_prefilled && list != null) {
      _prefilled = true;
      _controller.text = list.name;
    }
    final ready = !_renaming || list != null;
    final error = _error;
    return Scaffold(
      appBar: AppBar(
        title: Text(_renaming ? l10n.renameListTitle : l10n.createListTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) => TextField(
              key: const Key('listName'),
              controller: _controller,
              decoration: InputDecoration(
                labelText: l10n.listNameLabel,
                helperText: l10n.listNameHint,
                counterText: l10n.characterCounter(
                  listNameLength(value.text.trim()),
                  listNameMaxCharacters,
                ),
              ),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_error != null) {
                  setState(() => _error = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('submitListName'),
            onPressed: _saving || !ready || offline ? null : _submit,
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_renaming ? l10n.saveAction : l10n.createListSubmit),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _leave(null),
            child: Text(l10n.cancelAction),
          ),
        ],
      ),
    );
  }
}
