import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class _Clue {
  final String id, emoji, title, hint, exhibitId;
  final bool   found;
  const _Clue({required this.id, required this.emoji, required this.title,
    required this.hint, required this.exhibitId, this.found = false});
  _Clue copyWith({bool? found}) =>
    _Clue(id: id, emoji: emoji, title: title, hint: hint, exhibitId: exhibitId, found: found ?? this.found);
}

class TreasureHuntNotifier extends Notifier<List<_Clue>> {
  @override
  List<_Clue> build() => const [
    _Clue(id: '1', emoji: '🏺', title: 'The Ancient Vase', hint: 'Find the blue pottery from Ancient Greece in Gallery 1.',  exhibitId: 'exhibit_001'),
    _Clue(id: '2', emoji: '🗿', title: 'The Stone Face',   hint: 'Look for the carved stone face near the entrance of Gallery 2.', exhibitId: 'exhibit_002'),
    _Clue(id: '3', emoji: '📜', title: 'The Old Scroll',   hint: 'Seek the papyrus scroll in the Egyptian wing.',            exhibitId: 'exhibit_003'),
    _Clue(id: '4', emoji: '⚔️', title: 'The Knight's Sword', hint: 'A weapon used in medieval battles hangs in Gallery 3.',  exhibitId: 'exhibit_004'),
    _Clue(id: '5', emoji: '👑', title: 'The Royal Crown',  hint: 'Find the golden crown in the monarchy collection.',        exhibitId: 'exhibit_005'),
  ];

  void markFound(String id) {
    state = [for (final c in state) if (c.id == id) c.copyWith(found: true) else c];
  }
}

final treasureHuntProvider = NotifierProvider<TreasureHuntNotifier, List<_Clue>>(TreasureHuntNotifier.new);

class TreasureHuntScreen extends ConsumerWidget {
  const TreasureHuntScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clues     = ref.watch(treasureHuntProvider);
    final found     = clues.where((c) => c.found).length;
    final completed = found == clues.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Treasure Hunt 🗺️'),
        backgroundColor: const Color(0xFF2D4A3E),
        foregroundColor: Colors.white,
      ),
      body: Column(children: [
        // Progress header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF2D4A3E), Color(0xFF4A7C59)],
            ),
          ),
          child: Column(children: [
            Text(completed ? '🏆 Hunt Complete!' : '🔍 Find all ${clues.length} treasures!',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value:            found / clues.length,
              backgroundColor:  Colors.white24,
              valueColor:       const AlwaysStoppedAnimation<Color>(Color(0xFFFFD700)),
              minHeight:        8,
              borderRadius:     BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Text('$found / ${clues.length} found',
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),

        // Clues list
        Expanded(
          child: ListView.separated(
            padding:          const EdgeInsets.all(16),
            itemCount:        clues.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _ClueCard(
              clue:    clues[i],
              number:  i + 1,
              locked:  i > 0 && !clues[i - 1].found,
              onScan:  () => context.push('/ar?exhibitId=${clues[i].exhibitId}'),
              onFound: () => ref.read(treasureHuntProvider.notifier).markFound(clues[i].id),
            ).animate().fadeIn(delay: (i * 80).ms).slideX(begin: 0.1),
          ),
        ),

        if (completed)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: () => context.go('/home'),
                icon:  const Icon(Icons.celebration_rounded),
                label: const Text('Claim Your Trophy!'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700),
                  foregroundColor: Colors.black,
                  minimumSize:     const Size(double.infinity, 52),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _ClueCard extends StatelessWidget {
  final _Clue    clue;
  final int      number;
  final bool     locked;
  final VoidCallback onScan;
  final VoidCallback onFound;

  const _ClueCard({
    required this.clue, required this.number,
    required this.locked, required this.onScan, required this.onFound,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: clue.found
          ? const Color(0xFFE8F5E9)
          : locked ? Colors.grey.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: clue.found ? Colors.green.shade300
            : locked ? Colors.grey.shade200 : const Color(0xFF4A7C59).withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: clue.found ? [] : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          // Emoji / lock
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color:        clue.found ? Colors.green.shade100
                : locked ? Colors.grey.shade100 : const Color(0xFF4A7C59).withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: locked
              ? const Icon(Icons.lock_rounded, color: Colors.grey, size: 24)
              : clue.found
                ? const Icon(Icons.check_circle_rounded, color: Colors.green, size: 28)
                : Text(clue.emoji, style: const TextStyle(fontSize: 26)),
            ),
          ),
          const SizedBox(width: 14),

          // Clue info
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('#$number · ${clue.title}',
              style: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14,
                color: locked ? Colors.grey : Colors.black87,
                decoration: clue.found ? TextDecoration.lineThrough : null,
              )),
            const SizedBox(height: 4),
            Text(locked ? 'Complete the previous clue to unlock.' : clue.hint,
              style: TextStyle(
                fontSize: 12, color: locked ? Colors.grey.shade400 : Colors.grey.shade600),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          ])),

          // Action
          if (!locked && !clue.found) ...[
            const SizedBox(width: 10),
            Column(mainAxisSize: MainAxisSize.min, children: [
              IconButton.filled(
                icon:     const Icon(Icons.camera_alt_rounded, size: 20),
                onPressed: onScan,
                style:     IconButton.styleFrom(
                  backgroundColor: const Color(0xFF4A7C59),
                  foregroundColor: Colors.white,
                  minimumSize:     const Size(40, 40),
                ),
                tooltip: 'Scan with AR',
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: onFound,
                style:     TextButton.styleFrom(
                  padding: EdgeInsets.zero, minimumSize: const Size(40, 24)),
                child: const Text('Found!', style: TextStyle(fontSize: 11)),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}
