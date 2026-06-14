import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class ARScanRing extends StatefulWidget {
  final double progress;
  final bool   isScanning;
  const ARScanRing({super.key, required this.progress, required this.isScanning});
  @override
  State<ARScanRing> createState() => _ARScanRingState();
}

class _ARScanRingState extends State<ARScanRing> with SingleTickerProviderStateMixin {
  late AnimationController _rotCtrl;
  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  }
  @override
  void dispose() { _rotCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180, height: 180,
      child: Stack(alignment: Alignment.center, children: [
        // Outer rotating ring
        if (widget.isScanning)
          RotationTransition(
            turns: _rotCtrl,
            child: CustomPaint(size: const Size(180, 180), painter: _ScanRingPainter(0.25)),
          ),
        // Progress arc
        CustomPaint(
          size: const Size(160, 160),
          painter: _ProgressArcPainter(widget.progress),
        ),
        // Center icon
        Container(
          width: 70, height: 70,
          decoration: BoxDecoration(
            color:        AppColors.primary.withOpacity(0.15),
            shape:        BoxShape.circle,
            border:       Border.all(color: AppColors.primary.withOpacity(0.4), width: 1.5),
          ),
          child: Icon(
            widget.isScanning ? Icons.camera_alt_rounded : Icons.search_rounded,
            color: AppColors.primary, size: 30,
          ),
        ),
      ]),
    );
  }
}

class _ScanRingPainter extends CustomPainter {
  final double dashFraction;
  _ScanRingPainter(this.dashFraction);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color       = AppColors.primary.withOpacity(0.6)
      ..style       = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 1);
    canvas.drawArc(rect, 0, 6.28 * dashFraction, false, paint);
  }
  @override bool shouldRepaint(_) => true;
}

class _ProgressArcPainter extends CustomPainter {
  final double progress;
  _ProgressArcPainter(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = AppColors.primary.withOpacity(0.1)..style = PaintingStyle.stroke..strokeWidth = 4;
    final fg = Paint()..color = AppColors.primary..style = PaintingStyle.stroke..strokeWidth = 4..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 2);
    canvas.drawArc(rect, -1.5708, 6.2832, false, bg);
    if (progress > 0) canvas.drawArc(rect, -1.5708, 6.2832 * progress.clamp(0, 1), false, fg);
  }
  @override bool shouldRepaint(_) => true;
}
