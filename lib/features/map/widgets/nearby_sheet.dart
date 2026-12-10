import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router.dart';
import '../../places/places_providers.dart';

/// Bottom sheet listing the closest cooled places.
class NearbySheet extends ConsumerWidget {
  const NearbySheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearby = ref.watch(nearbyPlacesProvider);
    return DraggableScrollableSheet(
      initialChildSize: 0.25,
      minChildSize: 0.1,
      maxChildSize: 0.8,
      snap: true,
      builder: (context, controller) => Material(
        elevation: 8,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: CustomScrollView(
          controller: controller,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  ListTile(
                    title: Text(
                      'Cool places nearby',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            ...nearby.when(
              loading: () => [
                const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                SliverToBoxAdapter(
                  child: ListTile(title: Text('Could not load places: $e')),
                ),
              ],
              data: (items) => [
                SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final (:place, :meters) = items[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: place.acStatus.color,
                        foregroundColor: Colors.white,
                        child: Icon(place.category.icon),
                      ),
                      title: Text(place.name),
                      subtitle: Text(
                        '${place.acStatus.label} · ${formatDistance(meters)}',
                      ),
                      onTap: () => context.push(Routes.place(place.id)),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String formatDistance(double meters) => meters < 1000
    ? '${(meters / 10).round() * 10} m'
    : '${(meters / 1000).toStringAsFixed(1)} km';
