import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/location/location_providers.dart';
import '../features/map/map_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/place_detail/place_detail_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/report/report_screen.dart';

abstract final class Routes {
  static const onboarding = '/onboarding';
  static const map = '/';
  static const profile = '/profile';
  static String place(String id) => '/place/$id';
  static String report(String id) => '/place/$id/report';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.map,
    redirect: (context, state) {
      // Show onboarding once, until the user has answered the consent screen.
      final answered = ref.read(locationConsentProvider) != null;
      final atOnboarding = state.matchedLocation == Routes.onboarding;
      if (!answered && !atOnboarding) return Routes.onboarding;
      if (answered && atOnboarding) return Routes.map;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: Routes.map,
        builder: (context, state) => const MapScreen(),
        routes: [
          GoRoute(
            path: 'place/:id',
            builder: (context, state) =>
                PlaceDetailScreen(placeId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'report',
                builder: (context, state) =>
                    ReportScreen(placeId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
});
