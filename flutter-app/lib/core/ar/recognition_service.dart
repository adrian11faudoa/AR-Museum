import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Result of an exhibit recognition attempt
class RecognitionResult {
  final String exhibitId;
  final double confidence;
  final String source;
  const RecognitionResult({required this.exhibitId, required this.confidence, required this.source});
}

/// Dual-path exhibit recognition:
///   1. On-device TFLite (fast, offline-capable)
///   2. Server-side AWS Rekognition (accurate fallback)
///
/// NOTE: TFLite is enabled when tflite_flutter is properly configured.
/// This implementation provides the integration hooks and server fallback.
class ExhibitRecognitionService {
  final _dio = Dio();
  bool _modelLoaded = false;

  static const double _threshold = 0.75;

  Future<void> loadModel({required String museumId}) async {
    // tflite_flutter: load museum-specific CoreML/TFLite model
    // Model bundled in assets/ar_models/{museumId}_recognition.tflite
    // In production: Interpreter.fromAsset(...)
    _modelLoaded = false; // set to true once model loads
    debugPrint('[Recognition] Model loading for museum: $museumId');
  }

  /// On-device inference — fast path, no network
  Future<RecognitionResult?> recognize(Uint8List frameBytes) async {
    if (!_modelLoaded) return null;
    // In production: run TFLite inference on preprocessed frame
    // Return result if confidence >= _threshold
    return null;
  }

  /// Server-side Rekognition — accurate fallback
  Future<RecognitionResult?> recognizeServer(
    Uint8List frameBytes, {
    required String apiBaseUrl,
    required String museumId,
    required String authToken,
  }) async {
    try {
      final base64 = _encodeBase64(frameBytes);
      final res    = await _dio.post(
        '$apiBaseUrl/exhibits/recognize',
        data:    { 'imageBase64': base64, 'museumId': museumId },
        options: Options(headers: { 'Authorization': 'Bearer $authToken', 'X-Museum-ID': museumId }),
      );
      final data       = res.data as Map<String, dynamic>;
      final inner      = data['data'] as Map<String, dynamic>?;
      final exhibitId  = inner?['exhibitId'] as String?;
      final confidence = (inner?['confidence'] as num?)?.toDouble() ?? 0.0;

      if (exhibitId != null && confidence >= 0.70) {
        return RecognitionResult(exhibitId: exhibitId, confidence: confidence, source: 'server');
      }
    } on DioException catch (e) {
      debugPrint('[Recognition] Server error: ${e.message}');
    }
    return null;
  }

  String _encodeBase64(Uint8List bytes) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
    final buf   = StringBuffer();
    var i = 0;
    while (i < bytes.length) {
      final b0 = bytes[i++];
      final b1 = i < bytes.length ? bytes[i++] : 0;
      final b2 = i < bytes.length ? bytes[i++] : 0;
      buf.write(chars[b0 >> 2]);
      buf.write(chars[((b0 & 3) << 4) | (b1 >> 4)]);
      buf.write(chars[((b1 & 0xf) << 2) | (b2 >> 6)]);
      buf.write(chars[b2 & 0x3f]);
    }
    return buf.toString();
  }

  void dispose() { _modelLoaded = false; }
}
