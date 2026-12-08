import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

/// Compressed, EXIF-stripped JPEG bytes paired with its SHA-256 hex digest.
class ProcessedPhoto {
  const ProcessedPhoto({
    required this.bytes,
    required this.sha256Hex,
  });

  final Uint8List bytes;
  final String sha256Hex;
}

/// Contract for picking and sanitizing worksheet photos before upload.
abstract class ImageProcessor {
  Future<Result<ProcessedPhoto?>> pickAndCompress(ImageSource source);
}

/// Uses `image_picker` + `flutter_image_compress` (max 1600px, q85, EXIF stripped).
class DefaultImageProcessor implements ImageProcessor {
  DefaultImageProcessor({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  static const int maxBytes = 5 * 1024 * 1024;
  static const int maxDimension = 1600;
  static const int jpegQuality = 85;

  final ImagePicker _picker;

  /// Compresses raw image bytes, strips EXIF metadata, and hashes the result.
  static Future<Result<ProcessedPhoto>> compressAndHashBytes(
    Uint8List rawBytes,
  ) async {
    final compressed = await FlutterImageCompress.compressWithList(
      rawBytes,
      minWidth: maxDimension,
      minHeight: maxDimension,
      quality: jpegQuality,
      keepExif: false,
      format: CompressFormat.jpeg,
    );

    return validateAndWrapBytes(compressed);
  }

  /// Validates the 5 MB limit and computes the SHA-256 hex digest.
  static Result<ProcessedPhoto> validateAndWrapBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return const Failure(AppStrings.uploadError);
    }
    if (bytes.lengthInBytes > maxBytes) {
      return const Failure(AppStrings.photoTooLargeError);
    }
    final digest = sha256.convert(bytes).toString();
    return Success(ProcessedPhoto(bytes: bytes, sha256Hex: digest));
  }

  @override
  Future<Result<ProcessedPhoto?>> pickAndCompress(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source);
      if (picked == null) {
        return const Success(null);
      }

      final compressed = await FlutterImageCompress.compressWithFile(
        picked.path,
        minWidth: maxDimension,
        minHeight: maxDimension,
        quality: jpegQuality,
        keepExif: false,
        format: CompressFormat.jpeg,
      );

      if (compressed == null) {
        return const Failure(AppStrings.uploadError);
      }

      final validated = validateAndWrapBytes(compressed);
      return switch (validated) {
        Success(:final data) => Success(data),
        Failure(:final message) => Failure(message),
      };
    } catch (_) {
      return const Failure(AppStrings.uploadError);
    }
  }
}
