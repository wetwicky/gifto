import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/lists/lists_client.dart';

/// What the lists view (listsTitle) knows about the signed-in person's lists.
sealed class ListsState {
  const ListsState();
}

final class ListsReady extends ListsState {
  const ListsReady(this.lists);

  /// Oldest first.
  final List<Wishlist> lists;
}

final class ListsOnboardingRequired extends ListsState {
  const ListsOnboardingRequired();
}

final class ListsSignedOut extends ListsState {
  const ListsSignedOut();
}

final class ListsUnavailable extends ListsState {
  const ListsUnavailable();
}

/// The in-memory cache of the user's lists for this session. It lives
/// in the SessionScope, so signing out drops it.
final myListsProvider = AsyncNotifierProvider<MyListsController, ListsState>(
  MyListsController.new,
);

class MyListsController extends AsyncNotifier<ListsState> {
  @override
  Future<ListsState> build() => _load();

  Future<ListsState> _load() async {
    final auth = ref.read(authGatewayProvider);
    final ListsLoadOutcome outcome;
    try {
      outcome = await ref
          .read(listsClientProvider)
          .list(await auth.freshIdToken());
    } on Object {
      return const ListsUnavailable();
    }
    return switch (outcome) {
      ListsLoaded(:final lists) => ListsReady(List.unmodifiable(lists)),
      ListsLoadOnboardingRequired() => const ListsOnboardingRequired(),
      ListsLoadUnauthorized() => const ListsSignedOut(),
      ListsLoadFailed() => const ListsUnavailable(),
    };
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = AsyncData(await _load());
  }

  /// Reloads and returns the fresh state, for a screen that reacts to it.
  Future<ListsState> refreshed() async {
    final loaded = await _load();
    state = AsyncData(loaded);
    return loaded;
  }

  /// A created list is the newest: it goes at the end.
  void created(Wishlist list) => _update((lists) => [...lists, list]);

  /// A renamed list keeps its place.
  void renamed(Wishlist list) =>
      _update((lists) => [for (final l in lists) l.id == list.id ? list : l]);

  /// A deleted list is removed while keeping the order of the others.
  void removed(String listId) => _update(
    (lists) => [
      for (final l in lists)
        if (l.id != listId) l,
    ],
  );

  void _update(List<Wishlist> Function(List<Wishlist> lists) change) {
    final current = state.value;
    if (current is ListsReady) {
      state = AsyncData(ListsReady(List.unmodifiable(change(current.lists))));
    } else {
      ref.invalidateSelf();
    }
  }
}
