import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/lists/lists_client.dart';
import 'package:gifto/wishes/wishes_client.dart';

const maxCachedListDetails = 50;

/// What the list detail screen knows about a wishlist and its wishes.
sealed class ListDetailState {
  const ListDetailState();
}

final class ListDetailReady extends ListDetailState {
  const ListDetailReady(this.detail);

  final WishlistDetail detail;
}

final class ListDetailGone extends ListDetailState {
  const ListDetailGone();
}

final class ListDetailOnboardingRequiredState extends ListDetailState {
  const ListDetailOnboardingRequiredState();
}

final class ListDetailSignedOut extends ListDetailState {
  const ListDetailSignedOut();
}

final class ListDetailUnavailable extends ListDetailState {
  const ListDetailUnavailable();
}

/// Tracks insertion order of cached list details inside [SessionScope] to cap
/// memory cache at 50 entries (ADR 0003).
final _listDetailCacheOrderProvider = Provider<List<String>>((ref) => []);

final listDetailProvider =
    AsyncNotifierProvider.family<ListDetailController, ListDetailState, String>(
      ListDetailController.new,
    );

class ListDetailController extends AsyncNotifier<ListDetailState> {
  ListDetailController(this.listId);

  final String listId;
  ListDetailReady? _lastReady;

  @override
  Future<ListDetailState> build() {
    ref.listen(offlineStatusProvider, (_, next) {
      if (next == OfflineStatus.offline &&
          state.value is ListDetailUnavailable &&
          _lastReady != null) {
        state = AsyncData(_lastReady!);
      }
    });
    return _load();
  }

  ListDetailState _unavailable() =>
      ref.read(offlineStatusProvider) == OfflineStatus.offline &&
          _lastReady != null
      ? _lastReady!
      : const ListDetailUnavailable();

  Future<ListDetailState> _load() async {
    if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return _unavailable();
    }
    final auth = ref.read(authGatewayProvider);
    final ListDetailLoadOutcome outcome;
    try {
      final token = await auth.freshIdToken();
      if (!ref.mounted) return const ListDetailUnavailable();
      outcome = await ref.read(wishesClientProvider).getDetail(token, listId);
    } on Object {
      if (!ref.mounted) return const ListDetailUnavailable();
      return _unavailable();
    }
    if (!ref.mounted) return const ListDetailUnavailable();
    return switch (outcome) {
      ListDetailLoaded(:final detail) => _remember(detail),
      ListDetailNotFound() => _evict(),
      ListDetailOnboardingRequired() => _clear(
        const ListDetailOnboardingRequiredState(),
      ),
      ListDetailUnauthorized() => _clear(const ListDetailSignedOut()),
      ListDetailFailed() => _unavailable(),
    };
  }

  ListDetailState _clear(ListDetailState value) {
    _lastReady = null;
    return value;
  }

  ListDetailState _remember(WishlistDetail detail) {
    final order = ref.read(_listDetailCacheOrderProvider);
    order.remove(listId);
    order.add(listId);
    while (order.length > maxCachedListDetails) {
      final oldest = order.removeAt(0);
      if (oldest != listId) {
        ref.invalidate(listDetailProvider(oldest));
      }
    }
    return _lastReady = ListDetailReady(detail);
  }

  ListDetailState _evict() {
    ref.read(_listDetailCacheOrderProvider).remove(listId);
    _lastReady = null;
    return const ListDetailGone();
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    final loaded = await _load();
    if (ref.mounted) state = AsyncData(loaded);
  }

  Future<ListDetailState> refreshed() async {
    final loaded = await _load();
    if (ref.mounted) state = AsyncData(loaded);
    return loaded;
  }

  void added(WishItem wish) =>
      _update((detail) => detail.copyWith(wishes: [...detail.wishes, wish]));

  void updated(WishItem wish) => _update(
    (detail) => detail.copyWith(
      wishes: [for (final w in detail.wishes) w.id == wish.id ? wish : w],
    ),
  );

  void removed(String wishId) => _update(
    (detail) => detail.copyWith(
      wishes: [
        for (final w in detail.wishes)
          if (w.id != wishId) w,
      ],
    ),
  );

  void renamed(Wishlist list) => _update(
    (detail) => detail.copyWith(
      name: list.name,
      updatedAt: list.updatedAt,
      etag: list.etag,
    ),
  );

  /// Evicts this list detail from the in-memory session cache.
  void evict() {
    ref.read(_listDetailCacheOrderProvider).remove(listId);
    _lastReady = null;
    ref.invalidateSelf();
  }

  void _update(WishlistDetail Function(WishlistDetail detail) change) {
    final current = state.value;
    if (current is ListDetailReady) {
      final next = change(current.detail);
      _lastReady = ListDetailReady(
        next.copyWith(wishes: List.unmodifiable(next.wishes)),
      );
      state = AsyncData(_lastReady!);
    } else {
      ref.invalidateSelf();
    }
  }
}
