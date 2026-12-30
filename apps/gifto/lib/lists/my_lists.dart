import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/offline/offline_status.dart';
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
  ListsReady? _lastReady;

  @override
  Future<ListsState> build() {
    ref.listen(offlineStatusProvider, (_, next) {
      if (next == OfflineStatus.offline &&
          state.value is ListsUnavailable &&
          _lastReady != null) {
        state = AsyncData(_lastReady!);
      }
    });
    return _load();
  }

  ListsState _unavailable() =>
      ref.read(offlineStatusProvider) == OfflineStatus.offline &&
          _lastReady != null
      ? _lastReady!
      : const ListsUnavailable();

  Future<ListsState> _load() async {
    if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return _unavailable();
    }
    final auth = ref.read(authGatewayProvider);
    final ListsLoadOutcome outcome;
    try {
      final token = await auth.freshIdToken();
      if (!ref.mounted) return const ListsUnavailable();
      outcome = await ref.read(listsClientProvider).list(token);
    } on Object {
      if (!ref.mounted) return const ListsUnavailable();
      return _unavailable();
    }
    if (!ref.mounted) return const ListsUnavailable();
    return switch (outcome) {
      ListsLoaded(:final lists) => _lastReady = ListsReady(
        List.unmodifiable(lists),
      ),
      ListsLoadOnboardingRequired() => _clear(const ListsOnboardingRequired()),
      ListsLoadUnauthorized() => _clear(const ListsSignedOut()),
      ListsLoadFailed() => _unavailable(),
    };
  }

  ListsState _clear(ListsState value) {
    _lastReady = null;
    return value;
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    final loaded = await _load();
    if (ref.mounted) state = AsyncData(loaded);
  }

  /// Reloads and returns the fresh state, for a screen that reacts to it.
  Future<ListsState> refreshed() async {
    final loaded = await _load();
    if (ref.mounted) state = AsyncData(loaded);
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
      _lastReady = ListsReady(List.unmodifiable(change(current.lists)));
      state = AsyncData(_lastReady!);
    } else {
      ref.invalidateSelf();
    }
  }
}
