import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/visit_provider.dart';
import '../exhibits/providers/exhibit_provider.dart';

class MyCollectionScreen extends ConsumerWidget {
  const MyCollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitState = ref.watch(visitProvider);
    final bookmarkIds = visitState.bookmarks;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Collection'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Bookmarks'),
            Tab(text: 'Visited'),
            Tab(text: 'Badges'),
          ]),
        ),
        body: TabBarView(children: [
          _BookmarksTab(bookmarkIds: bookmarkIds),
          _VisitedTab(visitedIds: visitState.interactedExhibits),
          _BadgesTab(),
        ]),
      ),
    );
  }
}

class _BookmarksTab extends ConsumerWidget {
  final List<String> bookmarkIds;
  const _BookmarksTab({required this.bookmarkIds});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (bookmarkIds.isEmpty) return _EmptyState(
      icon:    Icons.bookmark_border_rounded,
      message: 'No bookmarks yet.\nTap the bookmark icon on any exhibit.',
    );

    return ListView.separated(
      padding:          const EdgeInsets.all(16),
      itemCount:        bookmarkIds.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final id = bookmarkIds[i];
        return ref.watch(exhibitByIdProvider(id)).when(
          loading: () => const _SkeletonTile(),
          error:   (_, __) => const SizedBox.shrink(),
          data:    (exhibit) => exhibit == null ? const SizedBox.shrink() : Card(
            child: ListTile(
              leading: Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color:        AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.museum_outlined, color: AppColors.primary),
              ),
              title:    Text(exhibit.displayTitle, style: const TextStyle(fontSize: 14)),
              subtitle: Text(exhibit.era ?? exhibit.category ?? '',
                style: const TextStyle(fontSize: 12)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon:      const Icon(Icons.view_in_ar_rounded, size: 20),
                  onPressed: () => context.push('/ar?exhibitId=${exhibit.id}'),
                  color:     AppColors.primary,
                ),
                IconButton(
                  icon:      const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onPressed: () => context.push('/exhibits/${exhibit.id}'),
                ),
              ]),
              onTap: () => context.push('/exhibits/${exhibit.id}'),
            ),
          ).animate().fadeIn(delay: (i * 50).ms),
        );
      },
    );
  }
}

class _VisitedTab extends StatelessWidget {
  final List<String> visitedIds;
  const _VisitedTab({required this.visitedIds});

  @override
  Widget build(BuildContext context) {
    if (visitedIds.isEmpty) return _EmptyState(
      icon:    Icons.history_rounded,
      message: 'No exhibits visited yet.\nStart exploring the museum!',
    );
    return ListView.builder(
      padding:    const EdgeInsets.all(16),
      itemCount:  visitedIds.length,
      itemBuilder: (_, i) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading:  const CircleAvatar(child: Icon(Icons.museum_rounded)),
          title:    Text('Exhibit ${visitedIds[i].substring(0, 8)}…'),
          subtitle: const Text('Visited today'),
          trailing: const Icon(Icons.check_circle_rounded, color: Colors.green),
        ),
      ).animate().fadeIn(delay: (i * 40).ms),
    );
  }
}

class _BadgesTab extends StatelessWidget {
  final List<_Badge> _badges = const [
    _Badge(emoji: '🏛️', name: 'First Visit',       desc: 'Welcome to the museum!',      earned: true),
    _Badge(emoji: '🔍', name: 'AR Explorer',       desc: 'Scan 5 exhibits with AR',      earned: true),
    _Badge(emoji: '🎓', name: 'Quiz Master',       desc: 'Score 100% on 3 quizzes',      earned: false),
    _Badge(emoji: '🗺️', name: 'Treasure Hunter',  desc: 'Complete the treasure hunt',   earned: false),
    _Badge(emoji: '📚', name: 'History Buff',      desc: 'Visit all galleries',          earned: false),
    _Badge(emoji: '⭐', name: 'Reviewer',          desc: 'Rate 10 exhibits',             earned: false),
  ];

  const _BadgesTab();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding:     const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, childAspectRatio: 0.85,
        crossAxisSpacing: 12, mainAxisSpacing: 12,
      ),
      itemCount:   _badges.length,
      itemBuilder: (_, i) => _BadgeTile(badge: _badges[i])
        .animate().fadeIn(delay: (i * 60).ms).scale(begin: const Offset(0.8, 0.8)),
    );
  }
}

class _Badge {
  final String emoji, name, desc;
  final bool   earned;
  const _Badge({required this.emoji, required this.name, required this.desc, required this.earned});
}

class _BadgeTile extends StatelessWidget {
  final _Badge badge;
  const _BadgeTile({required this.badge});
  @override
  Widget build(BuildContext context) => Container(
    padding:     const EdgeInsets.all(12),
    decoration:  BoxDecoration(
      color:        badge.earned
        ? AppColors.primary.withOpacity(0.08)
        : Colors.grey.withOpacity(0.05),
      borderRadius: BorderRadius.circular(16),
      border:       Border.all(
        color: badge.earned ? AppColors.primary.withOpacity(0.3) : Colors.grey.shade200,
      ),
    ),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(badge.emoji,
        style: TextStyle(fontSize: 32,
          color: badge.earned ? null : const Color(0x00000000)).copyWith(
          color: badge.earned ? null : Colors.grey.shade400)),
      if (!badge.earned)
        Positioned.fill(child: Container(
          decoration: BoxDecoration(
            color:        Colors.white.withOpacity(0.6),
            borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.lock_outline_rounded, color: Colors.grey, size: 20),
        )),
      const SizedBox(height: 8),
      Text(badge.name,
        style: TextStyle(
          fontSize: 11, fontWeight: FontWeight.w600,
          color: badge.earned ? AppColors.primary : Colors.grey),
        textAlign: TextAlign.center, maxLines: 2),
    ]),
  );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String   message;
  const _EmptyState({required this.icon, required this.message});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 56, color: Colors.grey.shade300),
      const SizedBox(height: 16),
      Text(message, textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey)),
    ]),
  );
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();
  @override
  Widget build(BuildContext context) => Container(
    height: 72,
    decoration: BoxDecoration(
      color:        Colors.grey.shade100,
      borderRadius: BorderRadius.circular(12),
    ),
  );
}
