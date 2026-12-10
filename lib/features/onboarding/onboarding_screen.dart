import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../location/location_providers.dart';

/// What the app does, plus the GDPR consent step that must come before
/// GPS is used. Declining still lets the user search the map.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  Future<void> _answer(BuildContext context, WidgetRef ref, bool allowed) async {
    await ref.read(locationConsentProvider.notifier).answer(allowed: allowed);
    if (context.mounted) context.go(Routes.map);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                Icons.ac_unit,
                size: 72,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'Wo ist AC?',
                style: text.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Find the nearest air-conditioned places when it gets hot, '
                'and tell others where it is cool.',
                style: text.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              Text('Use your location?', style: text.titleMedium),
              const SizedBox(height: 8),
              Text(
                'woistac uses your location only on this phone, to show '
                'cool places near you. It is never saved on our servers. '
                'You can change this later in your profile.',
                style: text.bodyMedium,
              ),
              TextButton(
                onPressed: () {
                  // TODO: link to the privacy policy once it is published.
                },
                child: const Text('Privacy policy'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => _answer(context, ref, true),
                child: const Text('Allow location'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _answer(context, ref, false),
                child: const Text('Not now, I will search'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
