import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/visit_provider.dart';

class TourPlayerScreen extends ConsumerStatefulWidget {
  final String tourId;
  const TourPlayerScreen({super.key, required this.tourId});
  @override
  ConsumerState<TourPlayerScreen> createState() => _TourPlayerScreenState();
}

class _TourPlayerScreenState extends ConsumerState<TourPlayerScreen> {
  int      _step      = 0;
  bool     _loading   = true;
  Map<String, dynamic>? _tour;
  List<dynamic> _sequence = [];

  @override
  void initState() {
    super.initState();
    _loadTour();
  }

  Future<void> _loadTour() async {
    try {
      final museumId = ref.read(visitProvider).museumId ?? '';
      final tours    = await ApiClient.instance.getTours(museumId);
      final tour     = tours.cast<Map<String,dynamic>>()
        .firstWhere((t) => t['id'] == widget.tourId, orElse: () => {});
      setState(() {
        _tour     = tour;
        _sequence = (tour['exhibitSequence'] as List?) ?? [];
        _loading  = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _next()  { if (_step < _sequence.length - 1) setState(() => _step++); }
  void _prev()  { if (_step > 0)                    setState(() => _step--); }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final total   = _sequence.length;
    final current = total > 0 ? _sequence[_step] as Map<String, dynamic> : null;
    final pct     = total > 0 ? (_step + 1) / total : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(_tour?['name'] as String? ?? 'Tour'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value:            pct,
            backgroundColor:  Colors.grey.shade200,
            valueColor:       AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      ),
      body: total == 0
        ? const Center(child: Text('Tour has no exhibits.'))
        : Column(children: [
            // Step header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color:   AppColors.primary.withOpacity(0.05),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('${_step + 1}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(
                  'Stop ${_step + 1} of $total',
                  style: Theme.of(context).textTheme.titleMedium,
                )),
                Text('~${_tour?['estimatedDurationMin'] ?? '?'} min total',
                  style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),

            // Exhibit card
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: AppColors.primary.withOpacity(0.2))),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(children: [
                        const Icon(Icons.museum_rounded, size: 64, color: AppColors.primary),
                        const SizedBox(height: 16),
                        Text(current?['exhibitId']?.toString() ?? 'Exhibit',
                          style: Theme.of(context).textTheme.headlineMedium,
                          textAlign: TextAlign.center),
                        if (current?['note'] != null) ...[
                          const SizedBox(height: 12),
                          Text(current!['note'].toString(),
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => context.push(
                              '/ar?exhibitId=${current?['exhibitId'] ?? ''}'),
                            icon:  const Icon(Icons.view_in_ar_rounded),
                            label: const Text('Launch AR'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => context.push(
                              '/exhibits/${current?['exhibitId'] ?? ''}'),
                            icon:  const Icon(Icons.info_outline_rounded),
                            label: const Text('View Details'),
                          ),
                        ),
                      ]),
                    ),
                  ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05),
                ]),
              ),
            ),

            // Navigation
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(children: [
                  if (_step > 0)
                    OutlinedButton.icon(
                      onPressed: _prev,
                      icon:  const Icon(Icons.arrow_back_rounded),
                      label: const Text('Previous'),
                    ),
                  const Spacer(),
                  if (_step < total - 1)
                    FilledButton.icon(
                      onPressed: _next,
                      icon:  const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Next Stop'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: () {
                        ref.read(visitProvider.notifier).logInteraction(
                          exhibitId: widget.tourId, type: 'tour_completed');
                        context.go('/home');
                      },
                      icon:  const Icon(Icons.celebration_rounded),
                      label: const Text('Complete Tour'),
                      style: FilledButton.styleFrom(backgroundColor: Colors.green),
                    ),
                ]),
              ),
            ),
          ]),
    );
  }
}
