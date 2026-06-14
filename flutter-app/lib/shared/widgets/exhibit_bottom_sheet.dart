import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../models/exhibit.dart';

class ExhibitBottomSheet extends StatelessWidget {
  final Exhibit      exhibit;
  final VoidCallback onQuizTap;
  final VoidCallback onDetailTap;
  final VoidCallback onBookmark;

  const ExhibitBottomSheet({
    super.key,
    required this.exhibit,
    required this.onQuizTap,
    required this.onDetailTap,
    required this.onBookmark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.4,
      minChildSize:     0.2,
      maxChildSize:     0.85,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color:        theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(controller: controller, padding: const EdgeInsets.all(20), children: [
          Center(child: Container(width: 40, height: 4,
            decoration: BoxDecoration(color: theme.dividerColor, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Text(exhibit.displayTitle, style: theme.textTheme.headlineMedium)),
            IconButton(icon: const Icon(Icons.bookmark_border_rounded), onPressed: onBookmark, color: AppColors.primary),
          ]),
          if (exhibit.era != null)
            Text(exhibit.era!, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.accent)),
          const SizedBox(height: 12),
          Text(exhibit.displayDesc, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: FilledButton.icon(
              onPressed: onDetailTap,
              icon:  const Icon(Icons.info_outline_rounded, size: 18),
              label: const Text('Full Details'),
            )),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(
              onPressed: onQuizTap,
              icon:  const Icon(Icons.quiz_outlined, size: 18),
              label: const Text('Take Quiz'),
            )),
          ]),
        ]),
      ),
    );
  }
}
