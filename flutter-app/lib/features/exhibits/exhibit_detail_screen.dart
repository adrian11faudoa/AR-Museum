import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/exhibit.dart';
import '../../shared/providers/visit_provider.dart';
import 'providers/exhibit_provider.dart';

class ExhibitDetailScreen extends ConsumerStatefulWidget {
  final String exhibitId;
  const ExhibitDetailScreen({super.key, required this.exhibitId});
  @override
  ConsumerState<ExhibitDetailScreen> createState() => _ExhibitDetailScreenState();
}

class _ExhibitDetailScreenState extends ConsumerState<ExhibitDetailScreen> {
  final _player    = AudioPlayer();
  bool  _playing   = false;
  bool  _bookmarked= false;

  @override
  void initState() {
    super.initState();
    ref.read(visitProvider.notifier).logInteraction(
      exhibitId: widget.exhibitId, type: 'ar_model_viewed');
  }

  @override
  void dispose() { _player.dispose(); super.dispose(); }

  Future<void> _toggleAudio(Exhibit exhibit) async {
    if (_playing) {
      await _player.pause();
      setState(() => _playing = false);
    } else if (exhibit.narrationUrl != null) {
      await _player.setUrl(exhibit.narrationUrl!);
      await _player.play();
      setState(() => _playing = true);
      ref.read(visitProvider.notifier).logInteraction(
        exhibitId: widget.exhibitId, type: 'audio_played');
    }
  }

  @override
  Widget build(BuildContext context) {
    final exhibitAsync = ref.watch(exhibitByIdProvider(widget.exhibitId));

    return Scaffold(
      body: exhibitAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:   (e, _) => Center(child: Text('Failed to load exhibit: $e')),
        data:    (exhibit) {
          if (exhibit == null) return const Center(child: Text('Exhibit not found'));
          return CustomScrollView(
            slivers: [
              // Hero header
              SliverAppBar(
                expandedHeight: 260,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(exhibit.displayTitle,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [AppColors.primary, AppColors.primaryLight],
                      ),
                    ),
                    child: const Center(
                      child: Icon(Icons.museum_rounded, size: 80, color: Colors.white24)),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: Icon(_bookmarked
                      ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      color: _bookmarked ? AppColors.accent : Colors.white),
                    onPressed: () {
                      setState(() => _bookmarked = !_bookmarked);
                      if (_bookmarked)
                        ref.read(visitProvider.notifier).bookmark(exhibit.id);
                      else
                        ref.read(visitProvider.notifier).removeBookmark(exhibit.id);
                    },
                    tooltip: _bookmarked ? 'Remove bookmark' : 'Bookmark',
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_rounded, color: Colors.white),
                    onPressed: () {},
                    tooltip: 'Share',
                  ),
                ],
              ),

              // Content
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(delegate: SliverChildListDelegate([

                  // Tags + era
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    if (exhibit.era != null)
                      _Chip(label: exhibit.era!, color: AppColors.accent),
                    if (exhibit.category != null)
                      _Chip(label: exhibit.category!),
                    ...exhibit.tags.take(3).map((t) => _Chip(label: t)),
                  ]).animate().fadeIn(delay: 100.ms),
                  const SizedBox(height: 20),

                  // AR Launch
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => context.push('/ar?exhibitId=${exhibit.id}'),
                      icon:  const Icon(Icons.view_in_ar_rounded),
                      label: const Text('Launch AR Experience'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16)),
                    ),
                  ).animate().fadeIn(delay: 150.ms),
                  const SizedBox(height: 12),

                  // Audio + Quiz row
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _toggleAudio(exhibit),
                        icon: Icon(_playing
                          ? Icons.pause_circle_outline_rounded
                          : Icons.play_circle_outline_rounded),
                        label: Text(_playing ? 'Pause Audio' : 'Audio Guide'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/quiz/${exhibit.id}'),
                        icon:  const Icon(Icons.quiz_outlined),
                        label: const Text('Take Quiz'),
                      ),
                    ),
                  ]).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 24),

                  // Description
                  Text('About this Exhibit',
                    style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Text(exhibit.displayDesc,
                    style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(height: 1.65),
                  ).animate().fadeIn(delay: 250.ms),
                  const SizedBox(height: 24),

                  // AR Assets list
                  if (exhibit.arAssets.isNotEmpty) ...[
                    Text('AR Content', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    ...exhibit.arAssets.map((a) => _AssetTile(asset: a)),
                  ],

                  // Rating
                  if (exhibit.avgRating != null) ...[
                    const SizedBox(height: 20),
                    Row(children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFE8A020), size: 20),
                      const SizedBox(width: 6),
                      Text('${exhibit.avgRating!.toStringAsFixed(1)} visitor rating',
                        style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  ],

                  const SizedBox(height: 80),
                ])),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color? color;
  const _Chip({required this.label, this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color:        (color ?? AppColors.primary).withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border:       Border.all(color: (color ?? AppColors.primary).withOpacity(0.3)),
    ),
    child: Text(label,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
        color: color ?? AppColors.primary)),
  );
}

class _AssetTile extends StatelessWidget {
  final ArAsset asset;
  const _AssetTile({required this.asset});
  @override
  Widget build(BuildContext context) {
    final icons = {
      'model_primary': Icons.view_in_ar_rounded,
      'audio_narration': Icons.headphones_rounded,
      'video_reconstruction': Icons.videocam_rounded,
      'sign_language_video': Icons.sign_language_rounded,
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icons[asset.assetType] ?? Icons.attach_file_rounded,
        color: AppColors.primary),
      title:    Text(asset.assetType.replaceAll('_', ' ').toUpperCase(),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      subtitle: Text('${asset.format?.toUpperCase() ?? 'FILE'} · '
        '${asset.fileSize != null ? '${(asset.fileSize! / 1024 / 1024).toStringAsFixed(1)} MB' : ''}',
        style: const TextStyle(fontSize: 11)),
      trailing: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
    );
  }
}
