import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/auth/auth_gateway.dart';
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
/// memory cache at 50 entries (ADR 0003, US-GFT-15 design §6.6).
final _listDetailCacheOrderProvider = Provider<List<String>>((ref) => []);

final listDetailProvider =
    AsyncNotifierProvider.family<ListDetailController, ListDetailState, String>(
      ListDetailController.new,
    );

class ListDetailController extends AsyncNotifier<ListDetailState> {
  ListDetailController(this.listId);

  final String listId;

  @override
  Future<ListDetailState> build() => _load();

  Future<ListDetailState> _load() async {
    final auth = ref.read(authGatewayProvider);
    final ListDetailLoadOutcome outcome;
    try {
      outcome = await ref
          .read(wishesClientProvider)
          .getDetail(await auth.freshIdToken(), listId);
    } on Object {
      return const ListDetailUnavailable();
    }
    return switch (outcome) {
      ListDetailLoaded(:final detail) => _remember(detail),
      ListDetailNotFound() => _evict(),
      ListDetailOnboardingRequired() =>
        const ListDetailOnboardingRequiredState(),
      ListDetailUnauthorized() => const ListDetailSignedOut(),
      ListDetailFailed() => const ListDetailUnavailable(),
    };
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
    return ListDetailReady(detail);
  }

  ListDetailState _evict() {
    ref.read(_listDetailCacheOrderProvider).remove(listId);
    return const ListDetailGone();
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = AsyncData(await _load());
  }

  Future<ListDetailState> refreshed() async {
    final loaded = await _load();
    state = AsyncData(loaded);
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

  /// Evicts this list detail from the in-memory session cache (US-GFT-38 §6.5).
  void evict() {
    ref.read(_listDetailCacheOrderProvider).remove(listId);
    ref.invalidateSelf();
  }

  void _update(WishlistDetail Function(WishlistDetail detail) change) {
    final current = state.value;
    if (current is ListDetailReady) {
      final next = change(current.detail);
      state = AsyncData(
        ListDetailReady(next.copyWith(wishes: List.unmodifiable(next.wishes))),
      );
    } else {
      ref.invalidateSelf();
    }
  }
}
