import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/exhibit.dart';
import '../exhibits/providers/exhibit_provider.dart';

class MuseumMapScreen extends ConsumerStatefulWidget {
  const MuseumMapScreen({super.key});
  @override
  ConsumerState<MuseumMapScreen> createState() => _MuseumMapScreenState();
}

class _MuseumMapScreenState extends ConsumerState<MuseumMapScreen> {
  int    _floor        = 1;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final exhibitsAsync = ref.watch(allExhibitsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Museum Map'),
        actions: [
          // Floor selector
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('1F')),
              ButtonSegment(value: 2, label: Text('2F')),
              ButtonSegment(value: 3, label: Text('3F')),
            ],
            selected:         {_floor},
            onSelectionChanged:(s) => setState(() => _floor = s.first),
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              textStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11)),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(children: [
        // Floor plan area
        Expanded(
          flex: 3,
          child: _FloorPlan(
            floor:      _floor,
            exhibits:   exhibitsAsync.value ?? [],
            selectedId: _selectedId,
            onExhibit:  (id) => setState(() => _selectedId = id),
          ),
        ),

        // Exhibit list for this floor
        Expanded(
          flex: 2,
          child: exhibitsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:   (e, _) => Center(child: Text('$e')),
            data:    (exhibits) {
              final filtered = exhibits.where((e) =>
                e.geolocation?.floor == _floor || exhibits.indexOf(e) % 3 == _floor - 1
              ).toList();
              if (filtered.isEmpty)
                filtered.addAll(exhibits.take(5));
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    Text('Floor $_floor Exhibits',
                      style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    Text('${filtered.length} exhibits',
                      style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount:       filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final e = filtered[i];
                      return ListTile(
                        leading: Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color:        AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.museum_outlined,
                            color: AppColors.primary, size: 20),
                        ),
                        title:    Text(e.displayTitle, style: const TextStyle(fontSize: 14)),
                        subtitle: Text(e.era ?? e.category ?? '',
                          style: const TextStyle(fontSize: 12)),
                        selected:     _selectedId == e.id,
                        selectedColor: AppColors.primary,
                        onTap: () => setState(() => _selectedId = e.id),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon:    const Icon(Icons.view_in_ar_rounded, size: 20),
                            onPressed: () => context.push('/ar?exhibitId=${e.id}'),
                            color:   AppColors.primary,
                            tooltip: 'Launch AR',
                          ),
                          IconButton(
                            icon:    const Icon(Icons.info_outline_rounded, size: 20),
                            onPressed: () => context.push('/exhibits/${e.id}'),
                            tooltip: 'Details',
                          ),
                        ]),
                      );
                    },
                  ),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

class _FloorPlan extends StatelessWidget {
  final int      floor;
  final List<Exhibit> exhibits;
  final String?  selectedId;
  final void Function(String) onExhibit;

  const _FloorPlan({
    required this.floor, required this.exhibits,
    required this.selectedId, required this.onExhibit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:        Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Stack(children: [
        // Grid background
        CustomPaint(painter: _GridPainter(), size: Size.infinite),

        // Museum layout silhouette
        Padding(
          padding: const EdgeInsets.all(20),
          child: CustomPaint(
            painter: _FloorPlanPainter(floor),
            size:    Size.infinite,
          ),
        ),

        // Exhibit pins
        ...List.generate(exhibits.take(8).length, (i) {
          final e    = exhibits[i];
          final cols = 4;
          final col  = i % cols;
          final row  = i ~/ cols;
          return Positioned(
            left:   60.0 + col * 80,
            top:    50.0 + row * 80,
            child:  GestureDetector(
              onTap: () => onExhibit(e.id),
              child: _ExhibitPin(
                label:    e.displayTitle,
                selected: selectedId == e.id,
              ),
            ),
          );
        }),

        // Floor label
        Positioned(
          bottom: 12, right: 16,
          child: Text('Floor $floor',
            style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )),
        ),
      ]),
    );
  }
}

class _ExhibitPin extends StatelessWidget {
  final String label;
  final bool   selected;
  const _ExhibitPin({required this.label, required this.selected});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: 32, height: 32,
      decoration: BoxDecoration(
        color:       selected ? AppColors.primary : Colors.white,
        shape:       BoxShape.circle,
        border:      Border.all(color: AppColors.primary, width: 2),
        boxShadow:   [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      child: Icon(Icons.museum_rounded,
        size: 16,
        color: selected ? Colors.white : AppColors.primary),
    ),
    const SizedBox(height: 2),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color:        Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(4),
        boxShadow:    [BoxShadow(color: Colors.black12, blurRadius: 2)],
      ),
      child: Text(label,
        style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w600),
        maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  ]);
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.grey.withOpacity(0.08)..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += 40)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    for (double y = 0; y < size.height; y += 40)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }
  @override bool shouldRepaint(_) => false;
}

class _FloorPlanPainter extends CustomPainter {
  final int floor;
  _FloorPlanPainter(this.floor);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color       = Colors.blueGrey.withOpacity(0.08)
      ..style       = PaintingStyle.fill;
    final border = Paint()
      ..color       = Colors.blueGrey.withOpacity(0.25)
      ..style       = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(10, 10, size.width - 20, size.height - 20),
      const Radius.circular(12));
    canvas.drawRRect(rect, paint);
    canvas.drawRRect(rect, border);
    // Gallery dividers
    final divPaint = Paint()..color = Colors.blueGrey.withOpacity(0.2)..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width / 2, 10), Offset(size.width / 2, size.height - 10), divPaint);
  }
  @override bool shouldRepaint(_) => false;
}

extension on Exhibit {
  Map<String, dynamic>? get geolocation => null; // placeholder — from DB
}
