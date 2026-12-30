import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/links/open_link.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/lists/my_lists.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/sharing/reservation_client.dart';
import 'package:gifto/wishes/list_detail.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const maxWishes = 200;

/// Wishlist detail screen showing a list and its wishes, oldest first.
class ListDetailScreen extends ConsumerStatefulWidget {
  const ListDetailScreen({required this.listId, super.key});

  final String listId;

  @override
  ConsumerState<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends ConsumerState<ListDetailScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _handledTerminal = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reloadIfOnline);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final current = ref.read(listDetailProvider(widget.listId));
      if (current is AsyncData<ListDetailState>) {
        if (ref.read(offlineStatusProvider) != OfflineStatus.offline) {
          _reloadIfOnline();
        } else {
          _reactToState(current.value);
        }
      }
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _reloadIfOnline() {
    if (!mounted || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    unawaited(ref.read(listDetailProvider(widget.listId).notifier).refreshed());
    ref.invalidate(ownerReservationsProvider(widget.listId));
  }

  Future<void> _routeOnboarding() async {
    await ref.read(meProfileProvider.notifier).reload();
    if (mounted) {
      context.go('/');
    }
  }

  void _reactToState(ListDetailState state) {
    if (_handledTerminal || !mounted) {
      return;
    }
    switch (state) {
      case ListDetailSignedOut():
        _handledTerminal = true;
        unawaited(signOut(ref));
      case ListDetailOnboardingRequiredState():
        _handledTerminal = true;
        unawaited(_routeOnboarding());
      case ListDetailGone():
        _handledTerminal = true;
        final l10n = AppLocalizations.of(context);
        final messenger = ScaffoldMessenger.of(context);
        context.go('/');
        ref.invalidate(listDetailProvider(widget.listId));
        unawaited(ref.read(myListsProvider.notifier).refreshed());
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.listGone)));
      case _:
        break;
    }
  }

  String _title(ListDetailState? detailState) {
    if (detailState is ListDetailReady) {
      return detailState.detail.name;
    }
    final listsState = ref.watch(myListsProvider).value;
    if (listsState is ListsReady) {
      for (final list in listsState.lists) {
        if (list.id == widget.listId) {
          return list.name;
        }
      }
    }
    return '';
  }

  Future<void> _renameList() async {
    await context.push(AppRoutes.renameListPath(widget.listId));
    if (mounted && ref.read(offlineStatusProvider) != OfflineStatus.offline) {
      await ref.read(listDetailProvider(widget.listId).notifier).refreshed();
    }
  }

  Future<void> _confirmDeleteList(WishlistDetail detail) async {
    final l10n = AppLocalizations.of(context);
    final outcome = await showDialog<ListDeleteOutcome>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) =>
          _DeleteListDialog(listId: widget.listId, detail: detail, l10n: l10n),
    );
    if (!mounted || outcome == null) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(listDetailProvider(widget.listId).notifier);
    switch (outcome) {
      case ListDeleted():
      case ListDeleteNotFound():
        _handledTerminal = true;
        ref.read(myListsProvider.notifier).removed(widget.listId);
        notifier.evict();
        context.go('/');
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.listDeleted)));
      case ListDeleteConflict():
        await notifier.refreshed();
        if (mounted) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.listDeleteConflict)));
        }
      case ListDeleteOnboardingRequired():
        _handledTerminal = true;
        await _routeOnboarding();
      case ListDeleteUnauthorized():
        _handledTerminal = true;
        await signOut(ref);
      case ListDeleteFailed():
        unawaited(ref.read(myListsProvider.notifier).refreshed());
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.listDeleteFailed)));
    }
  }

  Future<void> _confirmDelete(WishItem wish) async {
    final l10n = AppLocalizations.of(context);
    final outcome = await showDialog<WishDeleteOutcome>(
      context: context,
      builder: (dialogContext) =>
          _DeleteWishDialog(listId: widget.listId, wish: wish, l10n: l10n),
    );
    if (!mounted || outcome == null) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(listDetailProvider(widget.listId).notifier);
    switch (outcome) {
      case WishDeleted():
      case WishDeleteNotFound():
        notifier.removed(wish.id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.wishDeleted)));
      case WishDeleteConflict():
        await notifier.refreshed();
        if (mounted) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.wishDeleteConflict)));
        }
      case WishDeleteOnboardingRequired():
        await _routeOnboarding();
      case WishDeleteUnauthorized():
        await signOut(ref);
      case WishDeleteFailed():
        messenger.showSnackBar(SnackBar(content: Text(l10n.wishDeleteFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detailAsync = ref.watch(listDetailProvider(widget.listId));
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final value = detailAsync.value;

    ref.listen(offlineStatusProvider, (previous, next) {
      if (previous == OfflineStatus.offline && next == OfflineStatus.online) {
        _reloadIfOnline();
      }
    });

    ref.listen(listDetailProvider(widget.listId), (_, next) {
      if (next is AsyncData<ListDetailState>) {
        _reactToState(next.value);
      }
    });

    final ready = value is ListDetailReady ? value.detail : null;
    final showFab = ready != null && ready.wishes.isNotEmpty;
    final canAdd = !offline && (ready?.wishes.length ?? 0) < maxWishes;

    return Scaffold(
      appBar: AppBar(
        title: Text(_title(value)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        actions: [
          IconButton(
            key: const Key('shareListFromDetail'),
            tooltip: l10n.sharingTitle,
            icon: const Icon(Icons.share_outlined),
            onPressed: offline || ready == null
                ? null
                : () => context.push(AppRoutes.sharingPath(widget.listId)),
          ),
          IconButton(
            key: const Key('renameListFromDetail'),
            tooltip: l10n.renameListTitle,
            icon: const Icon(Icons.edit_outlined),
            onPressed: offline ? null : _renameList,
          ),
          IconButton(
            key: const Key('deleteListFromDetail'),
            tooltip: l10n.deleteListTooltip,
            icon: const Icon(Icons.delete_outline),
            onPressed: !offline && ready != null
                ? () => _confirmDeleteList(ready)
                : null,
          ),
        ],
      ),
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              key: const Key('addWishFab'),
              onPressed: canAdd
                  ? () => context.push(AppRoutes.newWishPath(widget.listId))
                  : null,
              icon: const Icon(Icons.add),
              label: Text(l10n.addWishAction),
            )
          : null,
      body: _body(l10n, detailAsync, value, offline),
    );
  }

  Widget _body(
    AppLocalizations l10n,
    AsyncValue<ListDetailState> detailAsync,
    ListDetailState? value,
    bool offline,
  ) {
    if (offline && value is ListDetailReady) {
      return _WishList(
        listId: widget.listId,
        wishes: value.detail.wishes,
        offline: true,
        onDelete: _confirmDelete,
      );
    }
    if (detailAsync is AsyncLoading<ListDetailState> && !detailAsync.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    return switch (value) {
      ListDetailReady(:final detail) => _WishList(
        listId: widget.listId,
        wishes: detail.wishes,
        offline: offline,
        onDelete: _confirmDelete,
      ),
      ListDetailUnavailable() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.listDetailLoadFailed),
            TextButton(
              onPressed: () =>
                  ref.read(listDetailProvider(widget.listId).notifier).reload(),
              child: Text(l10n.retryAction),
            ),
          ],
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _WishList extends ConsumerWidget {
  const _WishList({
    required this.listId,
    required this.wishes,
    required this.offline,
    required this.onDelete,
  });

  final String listId;
  final List<WishItem> wishes;
  final bool offline;
  final Future<void> Function(WishItem wish) onDelete;

  Future<void> _openLink(
    BuildContext context,
    WidgetRef ref,
    String link,
  ) async {
    final uri = Uri.tryParse(link);
    var opened = false;
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty) {
      try {
        opened = await ref.read(openLinkProvider)(uri);
      } on Object {
        opened = false;
      }
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final visible = ref.watch(ownerReservationsProvider(listId)).asData?.value;
    final reservations = {
      for (final item in visible?.items ?? <SharedReservation>[])
        item.wishId: item,
    };
    if (wishes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.wishesEmpty),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('addWishEmpty'),
              onPressed: offline
                  ? null
                  : () => context.push(AppRoutes.newWishPath(listId)),
              child: Text(l10n.addWishAction),
            ),
            if (offline) ...[
              const SizedBox(height: 16),
              Text(l10n.listDetailOffline),
            ],
          ],
        ),
      );
    }
    final full = wishes.length >= maxWishes;
    return RefreshIndicator(
      onRefresh: () async {
        if (!offline) {
          await ref.read(listDetailProvider(listId).notifier).refreshed();
          ref.invalidate(ownerReservationsProvider(listId));
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (offline)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.listDetailOffline),
            ),
          for (final wish in wishes)
            ListTile(
              key: Key('wish:${wish.id}'),
              title: Text(wish.name),
              subtitle:
                  wish.notes == null &&
                      wish.links.isEmpty &&
                      wish.amount == null &&
                      !reservations.containsKey(wish.id)
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (reservations[wish.id] case final reservation?)
                          Text(
                            reservation.displayName?.trim().isNotEmpty == true
                                ? l10n.reservedBy(reservation.displayName!)
                                : l10n.reservedUnnamed,
                          ),
                        if (wish.amount case final amount?)
                          Text(
                            '${formatWishAmount(amount.tenThousandths, french: Localizations.localeOf(context).languageCode == 'fr')} ${amount.currency}',
                          ),
                        if (wish.notes != null)
                          Text(
                            wish.notes!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        for (final link in wish.links)
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft,
                            ),
                            onPressed: () => _openLink(context, ref, link),
                            child: Text(
                              link,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.editWishTooltip(wish.name),
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: offline
                        ? null
                        : () => context.push(
                            AppRoutes.editWishPath(listId, wish.id),
                          ),
                  ),
                  IconButton(
                    tooltip: l10n.deleteWishTooltip(wish.name),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: offline ? null : () => onDelete(wish),
                  ),
                ],
              ),
            ),
          if (full)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.wishLimitReached),
            ),
        ],
      ),
    );
  }
}

class _DeleteWishDialog extends ConsumerStatefulWidget {
  const _DeleteWishDialog({
    required this.listId,
    required this.wish,
    required this.l10n,
  });

  final String listId;
  final WishItem wish;
  final AppLocalizations l10n;

  @override
  ConsumerState<_DeleteWishDialog> createState() => _DeleteWishDialogState();
}

class _DeleteWishDialogState extends ConsumerState<_DeleteWishDialog> {
  bool _deleting = false;

  Future<void> _delete() async {
    if (_deleting || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() => _deleting = true);
    WishDeleteOutcome outcome;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _deleting = false);
        return;
      }
      outcome = await ref
          .read(wishesClientProvider)
          .delete(
            token,
            widget.listId,
            widget.wish.id,
            ifMatch: widget.wish.etag,
          );
    } on Object {
      outcome = const WishDeleteFailed();
    }
    if (mounted) {
      Navigator.of(context).pop(outcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    return AlertDialog(
      title: Text(widget.l10n.deleteWishTitle),
      content: Text(widget.l10n.deleteWishText(widget.wish.name)),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.of(context).pop(),
          child: Text(widget.l10n.cancelAction),
        ),
        FilledButton(
          onPressed: _deleting || offline ? null : _delete,
          child: _deleting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.l10n.deleteAction),
        ),
      ],
    );
  }
}

class _DeleteListDialog extends ConsumerStatefulWidget {
  const _DeleteListDialog({
    required this.listId,
    required this.detail,
    required this.l10n,
  });

  final String listId;
  final WishlistDetail detail;
  final AppLocalizations l10n;

  @override
  ConsumerState<_DeleteListDialog> createState() => _DeleteListDialogState();
}

class _DeleteListDialogState extends ConsumerState<_DeleteListDialog> {
  bool _deleting = false;

  Future<void> _delete() async {
    if (_deleting || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    setState(() => _deleting = true);
    ListDeleteOutcome outcome;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _deleting = false);
        return;
      }
      outcome = await ref
          .read(listsClientProvider)
          .deleteList(token, widget.listId, ifMatch: widget.detail.etag);
    } on Object {
      outcome = const ListDeleteFailed();
    }
    if (mounted) {
      Navigator.of(context).pop(outcome);
    }
  }

  String _message() {
    return widget.l10n.deleteListConfirmationText(widget.detail.wishes.length);
  }

  @override
  Widget build(BuildContext context) {
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        title: Text(widget.l10n.deleteListTitle(widget.detail.name)),
        content: Text(_message()),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: _deleting ? null : () => Navigator.of(context).pop(),
            child: Text(widget.l10n.cancelAction),
          ),
          FilledButton(
            onPressed: _deleting || offline ? null : _delete,
            child: _deleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.l10n.deleteAction),
          ),
        ],
      ),
    );
  }
}
