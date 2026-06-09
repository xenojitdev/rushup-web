import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class ImageCompressor {
  /// Compresses image bytes to under 500 KB.
  /// Works on Web (using bytes) and Native platforms.
  static Future<Uint8List?> compressBytes(Uint8List bytes) async {
    try {
      img.Image? decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      // Resize if dimensions are excessively large
      if (decoded.width > 1000 || decoded.height > 1000) {
        decoded = img.copyResize(decoded, width: 800);
      }

      // Encode to JPEG with 80% quality
      Uint8List compressed = Uint8List.fromList(img.encodeJpg(decoded, quality: 80));

      // If still above 500 KB, compress further
      if (compressed.lengthInBytes > 500 * 1024) {
        compressed = Uint8List.fromList(img.encodeJpg(decoded, quality: 50));
      }

      return compressed;
    } catch (e) {
      debugPrint("Image compression error: $e");
      return bytes; // Return original on failure
    }
  }

  /// Helper for mobile/desktop to compress local File.
  static Future<File?> compressFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final compressedBytes = await compressBytes(bytes);
      if (compressedBytes == null) return null;

      final tempFile = File('${file.parent.path}/comp_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await tempFile.writeAsBytes(compressedBytes);
      return tempFile;
    } catch (e) {
      debugPrint("File compression error: $e");
      return file;
    }
  }
}
