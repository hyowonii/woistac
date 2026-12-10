import '../../../core/constants.dart';
import 'place.dart';

enum AcResult {
  on('AC on'),
  off('AC off or broken'),
  none('No AC here');

  const AcResult(this.label);
  final String label;
}

enum TempFeel { cool, ok, warm }

class AcReport {
  const AcReport({
    required this.placeId,
    required this.result,
    required this.createdAt,
    this.tempFeel,
  });

  final String placeId;
  final AcResult result;
  final TempFeel? tempFeel;
  final DateTime createdAt;
}

/// Applies the spec's rule: reports from the last 14 days beat everything
/// else; otherwise the baseline (OSM tag or category rule) stands.
AcStatus statusFromReports(
  List<AcReport> reports, {
  required AcStatus baseline,
  required DateTime now,
}) {
  final fresh = reports
      .where((r) => now.difference(r.createdAt) <= AppConstants.reportFreshness)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  if (fresh.isEmpty) return baseline;
  return fresh.first.result == AcResult.on ? AcStatus.confirmed : AcStatus.noAc;
}
