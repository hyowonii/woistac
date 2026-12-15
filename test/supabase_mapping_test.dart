import 'package:flutter_test/flutter_test.dart';
import 'package:woistac/features/places/data/supabase_places_repository.dart';
import 'package:woistac/features/places/domain/place.dart';
import 'package:woistac/features/places/domain/report.dart';

void main() {
  test('placeFromRow reads a nearby_places row', () {
    final place = placeFromRow({
      'id': '6f1c2a9e-0000-0000-0000-000000000001',
      'osm_id': 'way/123',
      'name': 'ALEXA Shopping Center',
      'category': 'shop',
      'lat': 52.5196,
      'lng': 13.4152,
      'address': 'Grunerstraße 20, 10179 Berlin',
      'opening_hours': 'Mo-Sa 10:00-20:00',
      'free_entry': true,
      'ac_status': 'confirmed',
      'ac_confidence': 'high',
      'last_confirmed_at': '2027-07-01T10:00:00+00:00',
      'source': 'osm',
      'distance_m': 290.4,
    });
    expect(place.category, PlaceCategory.shop);
    expect(place.acStatus, AcStatus.confirmed);
    expect(place.acConfidence, AcConfidence.high);
    expect(place.location.latitude, 52.5196);
    expect(place.freeEntry, isTrue);
    expect(place.lastConfirmedAt!.toUtc(), DateTime.utc(2027, 7, 1, 10));
  });

  test('placeFromRow maps no_ac, free cool rooms and missing fields', () {
    final place = placeFromRow({
      'id': 'x',
      'name': 'Kühler Raum',
      'category': 'free_cool_room',
      'lat': 52,
      'lng': 13,
      'ac_status': 'no_ac',
      'source': 'city',
    });
    expect(place.category, PlaceCategory.freeCoolRoom);
    expect(place.acStatus, AcStatus.noAc);
    expect(place.acConfidence, isNull);
    expect(place.lastConfirmedAt, isNull);
    expect(place.source, PlaceSource.city);
  });

  test('reportFromRow reads a reports row', () {
    final report = reportFromRow({
      'place_id': 'p',
      'ac_result': 'none',
      'temp_feel': 'warm',
      'created_at': '2027-07-01T12:00:00.123456+00:00',
    });
    expect(report.result, AcResult.none);
    expect(report.tempFeel, TempFeel.warm);
    expect(
      report.createdAt.toUtc(),
      DateTime.utc(2027, 7, 1, 12, 0, 0, 123, 456),
    );
  });
}
