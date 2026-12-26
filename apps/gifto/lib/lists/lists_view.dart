import 'dart:async';

import 'package:gifto/account/sign_out.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/lists/my_lists.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const maxLists = 50;

/// Body of the lists screen (listsTitle), shown once the profile is loaded.
class ListsView extends ConsumerWidget {
  const ListsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lists = ref.watch(myListsProvider);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final value = lists.value;
    ref.listen(myListsProvider, (_, next) {
      if (next is AsyncData<ListsState> && next.value is ListsSignedOut) {
        unawaited(signOut(ref));
      }
      // The profile decides whether onboarding routing applies.
      if (next is AsyncData<ListsState> &&
          next.value is ListsOnboardingRequired) {
        unawaited(ref.read(meProfileProvider.notifier).reload());
      }
    });

    if (offline && value is ListsReady) {
      return _Lists(lists: value.lists, offline: true);
    }
    if (lists is AsyncLoading<ListsState> && !lists.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    return switch (value) {
      ListsReady(:final lists) => _Lists(lists: lists, offline: offline),
      ListsOnboardingRequired() => const Center(
        child: CircularProgressIndicator(),
      ),
      ListsUnavailable() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.listsLoadFailed),
            TextButton(
              onPressed: () => ref.read(myListsProvider.notifier).reload(),
              child: Text(l10n.retryAction),
            ),
          ],
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// createListAction button, hidden while there is no list yet (the empty state has
/// its own button) and while the lists are not shown.
class CreateListFab extends ConsumerWidget {
  const CreateListFab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(myListsProvider).value;
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    if (value is! ListsReady || value.lists.isEmpty) {
      return const SizedBox.shrink();
    }
    final enabled = !offline && value.lists.length < maxLists;
    return FloatingActionButton.extended(
      key: const Key('createListFab'),
      onPressed: enabled ? () => context.push(AppRoutes.newList) : null,
      icon: const Icon(Icons.add),
      label: Text(l10n.createListAction),
    );
  }
}

class _Lists extends ConsumerWidget {
  const _Lists({required this.lists, required this.offline});

  final List<Wishlist> lists;
  final bool offline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (lists.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.listsEmpty),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('createListEmpty'),
              onPressed: offline ? null : () => context.push(AppRoutes.newList),
              child: Text(l10n.createListAction),
            ),
            if (offline) ...[
              const SizedBox(height: 16),
              Text(l10n.listsOffline),
            ],
          ],
        ),
      );
    }
    final full = lists.length >= maxLists;
    return RefreshIndicator(
      onRefresh: () async {
        if (!offline) {
          await ref.read(myListsProvider.notifier).refreshed();
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (offline)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.listsOffline),
            ),
          for (final list in lists)
            ListTile(
              key: Key('list:${list.id}'),
              title: Text(list.name),
              onTap: () => context.push(AppRoutes.listDetailPath(list.id)),
              trailing: IconButton(
                tooltip: l10n.renameListTooltip(list.name),
                icon: const Icon(Icons.edit_outlined),
                onPressed: offline
                    ? null
                    : () => context.push(AppRoutes.renameListPath(list.id)),
              ),
            ),
          if (full)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.listLimitReached),
            ),
        ],
      ),
    );
  }
}
