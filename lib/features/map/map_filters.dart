import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../places/domain/place.dart';
import '../places/places_providers.dart';

/// Selected category chips. Empty means "all categories".
final categoryFilterProvider =
    NotifierProvider<CategoryFilterNotifier, Set<PlaceCategory>>(
  CategoryFilterNotifier.new,
);

class CategoryFilterNotifier extends Notifier<Set<PlaceCategory>> {
  @override
  Set<PlaceCategory> build() => const {};

  void toggle(PlaceCategory category) {
    state = state.contains(category)
        ? ({...state}..remove(category))
        : {...state, category};
  }
}

/// Places shown as pins: unknown places are hidden (free cool rooms
/// keep their own pin), as the spec says,
/// and the category chips narrow the rest.
final visiblePlacesProvider = Provider<AsyncValue<List<Place>>>((ref) {
  final categories = ref.watch(categoryFilterProvider);
  return ref.watch(placesProvider).whenData(
        (places) => places
            .where(
              (p) =>
                  p.acStatus != AcStatus.unknown ||
                  p.category == PlaceCategory.freeCoolRoom,
            )
            .where(
              (p) => categories.isEmpty || categories.contains(p.category),
            )
            .toList(),
      );
});
