import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/ar/recognition_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/exhibit.dart';
import '../../shared/providers/visit_provider.dart';
import '../../shared/widgets/ar_info_panel.dart';
import '../../shared/widgets/ar_scan_ring.dart';
import '../../shared/widgets/exhibit_bottom_sheet.dart';
import '../exhibits/providers/exhibit_provider.dart';
import 'providers/ar_session_provider.dart';

class ARCameraScreen extends ConsumerStatefulWidget {
  final String? initialExhibitId;
  const ARCameraScreen({super.key, this.initialExhibitId});
  @override
  ConsumerState<ARCameraScreen> createState() => _ARCameraScreenState();
}

class _ARCameraScreenState extends ConsumerState<ARCameraScreen>
    with WidgetsBindingObserver {
  final _recognitionService = ExhibitRecognitionService();
  final _audioPlayer        = AudioPlayer();

  Exhibit?  _recognizedExhibit;
  bool      _isScanning     = false;
  bool      _isModelLoaded  = false;
  bool      _showInfoPanel  = true;
  bool      _audioPlaying   = false;
  double    _scanProgress   = 0.0;
  String    _statusMessage  = 'Point your camera at an exhibit';
  Timer?    _scanTimer;
  Timer?    _frameTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialExhibitId != null) _loadExhibitDirectly(widget.initialExhibitId!);
    else _startFrameRecognition();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scanTimer?.cancel();
    _frameTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _audioPlayer.pause();
  }

  void _startFrameRecognition() {
    _frameTimer = Timer.periodic(const Duration(milliseconds: 800), (_) => _simulateScan());
  }

  /// Simulates the AR recognition cycle.
  /// In production: replace with real ARCore/ARKit frame capture + TFLite inference.
  Future<void> _simulateScan() async {
    if (_isScanning || _recognizedExhibit != null) return;
    setState(() { _isScanning = true; _scanProgress = 0.0; });

    _scanTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      setState(() => _scanProgress = (t.tick * 50) / 1500.0);
      if (_scanProgress >= 1.0) t.cancel();
    });

    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() { _isScanning = false; _scanProgress = 0.0; });
    _scanTimer?.cancel();
  }

  Future<void> _onExhibitRecognized(String exhibitId, double confidence) async {
    _frameTimer?.cancel();
    setState(() => _statusMessage = 'Exhibit found! Loading AR content…');

    final exhibit = await ref.read(exhibitByIdProvider(exhibitId).future);
    if (exhibit == null || !mounted) return;

    setState(() { _recognizedExhibit = exhibit; _isModelLoaded = true; });
    ref.read(visitProvider.notifier).logInteraction(exhibitId: exhibitId, type: 'ar_recognized');
    ref.read(arSessionProvider.notifier).onRecognized(exhibitId, confidence);

    await _playAudio(exhibit);
    if (mounted) _showSheet(exhibit);
  }

  Future<void> _loadExhibitDirectly(String id) async {
    final exhibit = await ref.read(exhibitByIdProvider(id).future);
    if (exhibit != null) await _onExhibitRecognized(id, 1.0);
  }

  Future<void> _playAudio(Exhibit exhibit) async {
    if (exhibit.narrationUrl == null) return;
    try {
      await _audioPlayer.setUrl(exhibit.narrationUrl!);
      await _audioPlayer.play();
      setState(() => _audioPlaying = true);
      _audioPlayer.playerStateStream.listen((s) {
        if (s.processingState == ProcessingState.completed && mounted)
          setState(() => _audioPlaying = false);
      });
    } catch (_) {}
  }

  void _showSheet(Exhibit exhibit) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExhibitBottomSheet(
        exhibit:    exhibit,
        onQuizTap:  () { Navigator.pop(context); context.push('/quiz/${exhibit.id}'); },
        onDetailTap:() { Navigator.pop(context); context.push('/exhibits/${exhibit.id}'); },
        onBookmark: () => ref.read(visitProvider.notifier).bookmark(exhibit.id),
      ),
    );
  }

  void _reset() {
    setState(() {
      _recognizedExhibit = null;
      _isModelLoaded     = false;
      _statusMessage     = 'Point your camera at an exhibit';
    });
    _audioPlayer.stop();
    ref.read(arSessionProvider.notifier).reset();
    _startFrameRecognition();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        // Camera placeholder (replaced by ARView in production)
        Container(
          width: double.infinity, height: double.infinity,
          color: const Color(0xFF1A1A2E),
          child: const Center(
            child: Icon(Icons.camera_alt_rounded, size: 80, color: Colors.white12)),
        ),

        // Scan overlay
        if (_recognizedExhibit == null) _buildScanOverlay(),

        // Info panel
        if (_recognizedExhibit != null && _showInfoPanel)
          Positioned(
            left: 16, right: 16,
            top:  MediaQuery.of(context).padding.top + 64,
            child: ARInfoPanel(
              exhibit:   _recognizedExhibit!,
              onDismiss: () => setState(() => _showInfoPanel = false),
            ).animate().fadeIn().slideY(begin: -0.2),
          ),

        // Top bar
        _buildTopBar(),

        // Bottom controls
        _buildBottomControls(),
      ]),
    );
  }

  Widget _buildScanOverlay() => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      ARScanRing(progress: _scanProgress, isScanning: _isScanning),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
        child: Text(_statusMessage,
          style: const TextStyle(color: Colors.white, fontSize: 14), textAlign: TextAlign.center),
      ),
    ]),
  );

  Widget _buildTopBar() => Positioned(
    top: 0, left: 0, right: 0,
    child: Container(
      padding: EdgeInsets.only(
        top:    MediaQuery.of(context).padding.top + 8,
        left:   16, right: 16, bottom: 8),
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Colors.black87, Colors.transparent])),
      child: Row(children: [
        _ARBtn(icon: Icons.arrow_back_ios_new_rounded, onTap: () => context.pop(), tooltip: 'Back'),
        const Spacer(),
        if (_recognizedExhibit != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.85), borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 14),
              const SizedBox(width: 6),
              Text(_recognizedExhibit!.displayTitle,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        const Spacer(),
        _ARBtn(
          icon:    Icons.info_outline_rounded,
          onTap:   () => setState(() => _showInfoPanel = !_showInfoPanel),
          tooltip: 'Toggle info'),
      ]),
    ),
  );

  Widget _buildBottomControls() => Positioned(
    bottom: 0, left: 0, right: 0,
    child: Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 16,
        left: 24, right: 24, top: 16),
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.bottomCenter, end: Alignment.topCenter,
        colors: [Colors.black87, Colors.transparent])),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        if (_recognizedExhibit != null) ...[
          _ARBtn(
            icon:    _audioPlaying ? Icons.pause_rounded : Icons.volume_up_rounded,
            onTap:   () async {
              if (_audioPlaying) { await _audioPlayer.pause(); setState(() => _audioPlaying = false); }
              else               { await _audioPlayer.play();  setState(() => _audioPlaying = true);  }
            },
            tooltip: _audioPlaying ? 'Pause' : 'Play narration'),
          _ARBtn(icon: Icons.quiz_outlined,
            onTap: () => context.push('/quiz/${_recognizedExhibit!.id}'), tooltip: 'Quiz'),
          _ARBtn(icon: Icons.refresh_rounded, onTap: _reset, tooltip: 'Scan new exhibit'),
        ] else ...[
          _ARBtn(icon: Icons.qr_code_scanner, onTap: () {}, tooltip: 'Scan QR'),
          _ARBtn(icon: Icons.map_outlined,    onTap: () => context.push('/map'), tooltip: 'Map'),
          _ARBtn(icon: Icons.bookmark_border_rounded,
            onTap: () => context.push('/collection'), tooltip: 'Bookmarks'),
        ],
      ]),
    ),
  );
}

class _ARBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  const _ARBtn({required this.icon, required this.onTap, required this.tooltip});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48, height: 48,
        decoration: BoxDecoration(
          color:        Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
          border:       Border.all(color: Colors.white24),
          boxShadow:    [BoxShadow(color: Colors.black26, blurRadius: 8)],
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    ),
  );
}
