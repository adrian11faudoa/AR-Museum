import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../models/exhibit.dart';

class ARInfoPanel extends StatelessWidget {
  final Exhibit    exhibit;
  final VoidCallback onDismiss;

  const ARInfoPanel({super.key, required this.exhibit, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:     const EdgeInsets.all(16),
      decoration:  BoxDecoration(
        color:        AppColors.arOverlay,
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(color: Colors.white24),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.view_in_ar, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(exhibit.displayTitle,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          if (exhibit.era != null)
            Text(exhibit.era!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
        IconButton(
          onPressed: onDismiss,
          icon: const Icon(Icons.close, color: Colors.white54, size: 18),
          padding: EdgeInsets.zero, constraints: const BoxConstraints(),
        ),
      ]),
    );
  }
}
