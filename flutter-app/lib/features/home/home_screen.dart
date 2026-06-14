import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/exhibit.dart';
import '../../shared/widgets/exhibit_card.dart';
import '../../shared/widgets/section_header.dart';
import '../exhibits/providers/exhibit_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featured     = ref.watch(featuredExhibitsProvider);
    final allExhibits  = ref.watch(allExhibitsProvider);
    final activeTour   = ref.watch(activeTourProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 140,
            pinned:         true,
            flexibleSpace: FlexibleSpaceBar(
              title:      const Text('Discover'),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryLight],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.search_rounded),       onPressed: () {}, tooltip: 'Search'),
              IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () {}, tooltip: 'Notifications'),
            ],
          ),

          // AR Scan CTA
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _ARScanButton().animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
          )),

          // Active tour banner
          if (activeTour != null)
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _ActiveTourCard(tour: activeTour),
            )),

          // Featured
          const SliverToBoxAdapter(child: Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: SectionHeader(title: 'Featured Exhibits', actionLabel: 'See all'),
          )),

          featured.when(
            loading: () => const SliverToBoxAdapter(child: _RowSkeleton()),
            error:   (e, _) => SliverToBoxAdapter(child: _ErrorCard(error: '$e')),
            data:    (exhibits) => SliverToBoxAdapter(
              child: SizedBox(
                height: 230,
                child: ListView.separated(
                  scrollDirection:  Axis.horizontal,
                  padding:          const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount:        exhibits.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => ExhibitCard(
                    exhibit: exhibits[i],
                    onTap:   () => context.push('/exhibits/${exhibits[i].id}'),
                    onARTap: () => context.push('/ar?exhibitId=${exhibits[i].id}'),
                  ).animate().fadeIn(delay: (i * 60).ms),
                ),
              ),
            ),
          ),

          // All exhibits grid
          const SliverToBoxAdapter(child: Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: SectionHeader(title: 'All Exhibits'),
          )),

          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: allExhibits.when(
              loading: () => const SliverToBoxAdapter(
                child: Center(child: CircularProgressIndicator())),
              error: (e, _) => SliverToBoxAdapter(child: _ErrorCard(error: '$e')),
              data: (exhibits) => SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, childAspectRatio: 0.78,
                  crossAxisSpacing: 12, mainAxisSpacing: 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (_, i) => ExhibitCard(
                    exhibit: exhibits[i],
                    compact: true,
                    onTap:   () => context.push('/exhibits/${exhibits[i].id}'),
                    onARTap: () => context.push('/ar?exhibitId=${exhibits[i].id}'),
                  ).animate().fadeIn(delay: (i * 40).ms),
                  childCount: exhibits.length,
                ),
              ),
            ),
          ),

          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:       () => context.push('/ar'),
        icon:            const Icon(Icons.camera_alt_rounded),
        label:           const Text('Scan Exhibit'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}

class _ARScanButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.push('/ar'),
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: AppColors.primary.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 16),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Point at an Exhibit',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          SizedBox(height: 4),
          Text('Tap to launch AR camera',
            style: TextStyle(color: Colors.white70, fontSize: 13)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white60, size: 16),
      ]),
    ),
  );
}

class _ActiveTourCard extends StatelessWidget {
  final dynamic tour;
  const _ActiveTourCard({required this.tour});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color:        Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(16),
      border:       Border.all(color: Theme.of(context).colorScheme.secondary.withOpacity(0.3)),
    ),
    child: Row(children: [
      Icon(Icons.tour_rounded, color: Theme.of(context).colorScheme.secondary),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Active Tour', style: Theme.of(context).textTheme.labelLarge),
        Text(tour.name?.toString() ?? '', style: Theme.of(context).textTheme.bodySmall),
      ])),
      TextButton(onPressed: () => context.push('/tour/${tour.id}'), child: const Text('Continue')),
    ]),
  );
}

class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 230,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, __) => Container(
        width: 160,
        decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  final String error;
  const _ErrorCard({required this.error});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      Icon(Icons.error_outline, color: Colors.red.shade400),
      const SizedBox(width: 10),
      Expanded(child: Text(error, style: TextStyle(color: Colors.red.shade700, fontSize: 12))),
    ]),
  );
}
