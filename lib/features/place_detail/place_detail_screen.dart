import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/router.dart';
import '../places/domain/place.dart';
import '../places/places_providers.dart';

/// Name, category, opening hours, AC status, recent reports,
/// "Open in Google Maps" and a report button.
class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.placeId});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(placeProvider(placeId));
    return Scaffold(
      appBar: AppBar(),
      body: place.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load place: $e')),
        data: (place) => place == null
            ? const Center(child: Text('Place not found'))
            : _PlaceDetail(place: place),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: const Icon(Icons.ac_unit),
            label: const Text('Report AC'),
            onPressed: () => context.push(Routes.report(placeId)),
          ),
        ),
      ),
    );
  }
}

class _PlaceDetail extends ConsumerWidget {
  const _PlaceDetail({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final reports = ref.watch(placeReportsProvider(place.id)).value ?? const [];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(place.name, style: text.headlineSmall),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(place.category.icon, size: 18),
            const SizedBox(width: 6),
            Text(place.category.label),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: CircleAvatar(backgroundColor: place.acStatus.color),
            title: Text('AC: ${place.acStatus.label}'),
            subtitle: Text(
              place.lastConfirmedAt == null
                  ? 'Not confirmed recently'
                  : 'Confirmed ${timeAgo(place.lastConfirmedAt!)}',
            ),
          ),
        ),
        if (place.address case final address?)
          ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(address),
          ),
        if (place.openingHours case final hours?)
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(hours),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.map_outlined),
          label: const Text('Open in Google Maps'),
          onPressed: () => openInMaps(place),
        ),
        if (Platform.isIOS)
          TextButton(
            onPressed: () => openInMaps(place, apple: true),
            child: const Text('Open in Apple Maps'),
          ),
        const SizedBox(height: 16),
        Text('Recent reports', style: text.titleMedium),
        if (reports.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No reports yet. Be the first!'),
          ),
        for (final r in reports.take(5))
          ListTile(
            dense: true,
            title: Text(r.result.label),
            trailing: Text(timeAgo(r.createdAt)),
          ),
      ],
    );
  }
}

/// Opens the place in Google Maps (free URL, no API key), or Apple Maps.
Future<void> openInMaps(Place place, {bool apple = false}) {
  final query = '${place.name}, ${place.address ?? ''}'.trim();
  final lat = place.location.latitude;
  final lng = place.location.longitude;
  final uri = apple
      ? Uri.https('maps.apple.com', '/', {'q': place.name, 'll': '$lat,$lng'})
      : Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query': place.address == null ? '$lat,$lng' : query,
        });
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

String timeAgo(DateTime time, {DateTime? now}) {
  final d = (now ?? DateTime.now()).difference(time);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}
