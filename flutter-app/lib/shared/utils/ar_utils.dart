import 'dart:typed_data';
import 'dart:io';

class ARUtils {
  /// Returns 'ios' or 'android' based on current platform
  static String get currentPlatform => Platform.isIOS ? 'ios' : 'android';

  /// Preferred model format for current platform
  static String get preferredModelFormat => Platform.isIOS ? 'usdz' : 'glb';

  /// Selects the best matching asset URL from a list
  static String? selectBestModelUrl(List<Map<String, dynamic>> assets) {
    final pref = preferredModelFormat;
    for (final a in assets) {
      if ((a['format'] as String?)?.toLowerCase() == pref) return a['cdnUrl'] as String?;
    }
    // fallback to gltf
    for (final a in assets) {
      if ((a['format'] as String?)?.toLowerCase() == 'gltf') return a['cdnUrl'] as String?;
    }
    return assets.isNotEmpty ? assets.first['cdnUrl'] as String? : null;
  }

  /// Encodes image bytes to base64 string for recognition API
  static String encodeImageToBase64(Uint8List bytes) {
    final buffer = StringBuffer();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
    var i = 0;
    while (i < bytes.length) {
      final b0 = bytes[i++];
      final b1 = i < bytes.length ? bytes[i++] : 0;
      final b2 = i < bytes.length ? bytes[i++] : 0;
      buffer.write(chars[b0 >> 2]);
      buffer.write(chars[((b0 & 3) << 4) | (b1 >> 4)]);
      buffer.write(chars[((b1 & 0xf) << 2) | (b2 >> 6)]);
      buffer.write(chars[b2 & 0x3f]);
    }
    return buffer.toString();
  }
}
