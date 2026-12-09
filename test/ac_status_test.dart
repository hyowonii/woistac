import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:woistac/features/places/domain/place.dart';
import 'package:woistac/features/places/domain/report.dart';
import 'package:woistac/features/places/places_providers.dart';

void main() {
  final now = DateTime(2027, 7, 1, 12);
  AcReport report(AcResult r, Duration age) =>
      AcReport(placeId: 'p', result: r, createdAt: now.subtract(age));

  group('statusFromReports', () {
    test('keeps the baseline without fresh reports', () {
      expect(
        statusFromReports(
          [report(AcResult.on, const Duration(days: 20))],
          baseline: AcStatus.likely,
          now: now,
        ),
        AcStatus.likely,
      );
    });

    test('a fresh AC on report confirms', () {
      expect(
        statusFromReports(
          [report(AcResult.on, const Duration(hours: 2))],
          baseline: AcStatus.unknown,
          now: now,
        ),
        AcStatus.confirmed,
      );
    });

    test('a newer AC off report beats an older AC on', () {
      expect(
        statusFromReports(
          [
            report(AcResult.on, const Duration(days: 3)),
            report(AcResult.off, const Duration(hours: 1)),
          ],
          baseline: AcStatus.likely,
          now: now,
        ),
        AcStatus.noAc,
      );
    });
  });

  test('sortByDistance puts the closest place first', () {
    Place place(String id, double lat) => Place(
          id: id,
          name: id,
          category: PlaceCategory.cafe,
          location: LatLng(lat, 13.4),
          acStatus: AcStatus.likely,
        );
    final sorted = sortByDistance(
      [place('far', 52.60), place('near', 52.521)],
      const LatLng(52.52, 13.4),
    );
    expect(sorted.map((e) => e.place.id), ['near', 'far']);
    expect(sorted.first.meters, lessThan(200));
  });
}
