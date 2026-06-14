import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../models/exhibit.dart';

class ExhibitCard extends StatelessWidget {
  final Exhibit      exhibit;
  final VoidCallback onTap;
  final VoidCallback onARTap;
  final bool         compact;

  const ExhibitCard({
    super.key,
    required this.exhibit,
    required this.onTap,
    required this.onARTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width:  compact ? 150 : 180,
        decoration: BoxDecoration(
          color:        theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Container(
                height: compact ? 100 : 120,
                color:  Colors.grey.shade100,
                child:  Stack(
                  children: [
                    const Center(child: Icon(Icons.museum_outlined, size: 40, color: Colors.grey)),
                    Positioned(
                      top: 8, right: 8,
                      child: GestureDetector(
                        onTap: onARTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color:        AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.view_in_ar, color: Colors.white, size: 12),
                            SizedBox(width: 4),
                            Text('AR', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  exhibit.displayTitle,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 13),
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                ),
                if (exhibit.era != null) ...[
                  const SizedBox(height: 3),
                  Text(exhibit.era!, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
                if (exhibit.avgRating != null) ...[
                  const SizedBox(height: 5),
                  Row(children: [
                    const Icon(Icons.star_rounded, size: 13, color: Color(0xFFE8A020)),
                    const SizedBox(width: 3),
                    Text(exhibit.avgRating!.toStringAsFixed(1), style: theme.textTheme.bodySmall),
                  ]),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
