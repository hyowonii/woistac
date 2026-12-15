import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../places/data/supabase_places_repository.dart';
import '../places/domain/report.dart';
import '../places/places_providers.dart';

/// Three large buttons and an optional temperature feel. Should take
/// under 10 seconds. With the Supabase backend, reporting needs sign-in.
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.placeId});

  final String placeId;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  AcResult? _result;
  TempFeel? _feel;
  bool _sending = false;

  Future<void> _submit() async {
    final result = _result;
    if (result == null) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(placesRepositoryProvider)
          .submitReport(
            AcReport(
              placeId: widget.placeId,
              result: result,
              tempFeel: _feel,
              createdAt: DateTime.now(),
            ),
          );
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is SignInRequiredException || e is ReportTooSoonException
                ? e.toString()
                : 'Could not send your report. Please try again.',
          ),
        ),
      );
      return;
    }
    ref
      ..invalidate(placesProvider)
      ..invalidate(placeReportsProvider(widget.placeId));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Thanks! Your report helps others.')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final place = ref.watch(placeProvider(widget.placeId)).value;
    return Scaffold(
      appBar: AppBar(title: Text(place?.name ?? 'Report AC')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'How is the AC right now?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          for (final r in AcResult.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _result == r
                  ? FilledButton(
                      onPressed: () => setState(() => _result = r),
                      child: Text(r.label),
                    )
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: () => setState(() => _result = r),
                      child: Text(r.label),
                    ),
            ),
          const SizedBox(height: 8),
          Text(
            'How does it feel? (optional)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SegmentedButton<TempFeel>(
            emptySelectionAllowed: true,
            segments: const [
              ButtonSegment(value: TempFeel.cool, label: Text('Cool')),
              ButtonSegment(value: TempFeel.ok, label: Text('OK')),
              ButtonSegment(value: TempFeel.warm, label: Text('Warm')),
            ],
            selected: {?_feel},
            onSelectionChanged: (s) =>
                setState(() => _feel = s.isEmpty ? null : s.first),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _result == null || _sending ? null : _submit,
            child: const Text('Submit'),
          ),
        ),
      ),
    );
  }
}
