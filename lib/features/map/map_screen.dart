import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/router.dart';
import '../location/location_providers.dart';
import '../location/location_service.dart';
import '../places/domain/place.dart';
import '../places/places_providers.dart';
import 'map_filters.dart';
import 'widgets/nearby_sheet.dart';
import 'widgets/place_marker.dart';

/// Home screen: full-screen OSM map, search and filters on top,
/// "near me" button, and a sheet with the closest cooled places.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _onNearMe() async {
    final consent = ref.read(locationConsentProvider);
    if (consent != true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Use your location?'),
          content: const Text(
            'Your location is used only on this phone to show nearby cool '
            'places. It is never saved on our servers.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Allow'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await ref.read(currentPositionProvider.notifier).locate();
  }

  void _onSearch(String query) {
    // TODO: search names in the backend and areas with a geocoding API.
    final places = ref.read(placesProvider).value ?? const <Place>[];
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return;
    final match = places.where((p) => p.name.toLowerCase().contains(q));
    if (match.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No place found for "$query"')),
      );
      return;
    }
    _mapController.move(match.first.location, AppConstants.nearMeZoom);
  }

  void _showLocationError(LocationException e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.message),
        action: e.failure == LocationFailure.denied
            ? null
            : SnackBarAction(
                label: 'Settings',
                onPressed: () => ref
                    .read(locationServiceProvider)
                    .openSettingsFor(e.failure),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<LatLng?>>(currentPositionProvider, (prev, next) {
      final position = next.value;
      if (!next.isLoading && position != null && position != prev?.value) {
        _mapController.move(position, AppConstants.nearMeZoom);
      }
      final error = next.error;
      if (!next.isLoading && error is LocationException) {
        _showLocationError(error);
      }
    });

    final places = ref.watch(visiblePlacesProvider).value ?? const <Place>[];
    final position = ref.watch(currentPositionProvider);

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: AppConstants.berlinCenter,
              initialZoom: AppConstants.defaultZoom,
            ),
            children: [
              TileLayer(
                urlTemplate: AppConstants.tileUrlTemplate,
                userAgentPackageName: AppConstants.userAgentPackageName,
              ),
              MarkerLayer(
                markers: [
                  for (final place in places)
                    Marker(
                      point: place.location,
                      width: 36,
                      height: 36,
                      child: PlaceMarker(
                        place: place,
                        onTap: () => context.push(Routes.place(place.id)),
                      ),
                    ),
                  if (position.value case final me?)
                    Marker(
                      point: me,
                      width: 22,
                      height: 22,
                      child: const UserLocationDot(),
                    ),
                ],
              ),
              // Required by the ODbL license: keep visible on the map.
              RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap contributors',
                    onTap: () =>
                        launchUrl(Uri.parse(AppConstants.osmCopyrightUrl)),
                  ),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: _SearchBar(onSubmitted: _onSearch),
                ),
                const _FilterChips(),
              ],
            ),
          ),
          const NearbySheet(),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 112),
        child: FloatingActionButton.small(
          tooltip: 'Near me',
          onPressed: position.isLoading ? null : _onNearMe,
          child: position.isLoading
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onSubmitted});

  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return SearchBar(
      hintText: 'Search a place or area',
      leading: const Icon(Icons.search),
      onSubmitted: onSubmitted,
      trailing: [
        IconButton(
          tooltip: 'Profile',
          icon: const Icon(Icons.person_outline),
          onPressed: () => context.push(Routes.profile),
        ),
      ],
    );
  }
}

class _FilterChips extends ConsumerWidget {
  const _FilterChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(categoryFilterProvider);
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          for (final category in PlaceCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: Icon(category.icon, size: 18),
                label: Text(category.label),
                selected: selected.contains(category),
                onSelected: (_) =>
                    ref.read(categoryFilterProvider.notifier).toggle(category),
              ),
            ),
        ],
      ),
    );
  }
}
