import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../location/location_providers.dart';

/// Sign-in, my reports, favorites, settings, Impressum and privacy policy.
/// Most entries are placeholders until the Supabase backend exists.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(locationConsentProvider) ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.login),
            title: Text('Sign in'),
            subtitle: Text('Needed to report AC. Browsing works without it.'),
            // TODO: Supabase Auth (email, Apple, Google).
          ),
          const ListTile(
            leading: Icon(Icons.history),
            title: Text('My reports'),
          ),
          const ListTile(
            leading: Icon(Icons.favorite_border),
            title: Text('Favorites'),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.my_location),
            title: const Text('Use my location'),
            subtitle: const Text('Only on this phone, never saved'),
            value: consent,
            onChanged: (v) =>
                ref.read(locationConsentProvider.notifier).answer(allowed: v),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.privacy_tip_outlined),
            title: Text('Privacy policy'),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Impressum'),
          ),
          const AboutListTile(
            icon: Icon(Icons.map_outlined),
            applicationName: 'woistac',
            aboutBoxChildren: [
              Text('Map data © OpenStreetMap contributors (ODbL).'),
            ],
          ),
        ],
      ),
    );
  }
}
