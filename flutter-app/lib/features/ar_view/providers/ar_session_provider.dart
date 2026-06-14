import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ARSessionStatus { idle, scanning, recognized, error }

class ARSessionState {
  final ARSessionStatus status;
  final String?         recognizedExhibitId;
  final double          confidence;
  final bool            modelLoaded;

  const ARSessionState({
    this.status              = ARSessionStatus.idle,
    this.recognizedExhibitId,
    this.confidence          = 0.0,
    this.modelLoaded         = false,
  });

  ARSessionState copyWith({
    ARSessionStatus? status,
    String?          recognizedExhibitId,
    double?          confidence,
    bool?            modelLoaded,
  }) => ARSessionState(
    status:               status               ?? this.status,
    recognizedExhibitId:  recognizedExhibitId  ?? this.recognizedExhibitId,
    confidence:           confidence           ?? this.confidence,
    modelLoaded:          modelLoaded          ?? this.modelLoaded,
  );
}

class ARSessionNotifier extends Notifier<ARSessionState> {
  @override
  ARSessionState build() => const ARSessionState();

  void startScanning() => state = state.copyWith(status: ARSessionStatus.scanning);

  void onRecognized(String exhibitId, double confidence) => state = state.copyWith(
    status:              ARSessionStatus.recognized,
    recognizedExhibitId: exhibitId,
    confidence:          confidence,
  );

  void onModelLoaded() => state = state.copyWith(modelLoaded: true);

  void reset() => state = const ARSessionState();
}

final arSessionProvider =
    NotifierProvider<ARSessionNotifier, ARSessionState>(ARSessionNotifier.new);
