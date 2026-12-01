import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../constants/app_constants.dart';

/// Hasil pemilihan dan kompresi gambar.
class PickedImageResult {
  const PickedImageResult({required this.file, required this.extension});

  final File file;
  final String extension;
}

/// Exception khusus validasi atau proses gambar.
class ImageValidationException implements Exception {
  const ImageValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Helper memilih gambar dari kamera/galeri, validasi format & ukuran 5 MB, serta kompresi <= 1280px.
class ImageHelper {
  ImageHelper._();

  static final ImagePicker _picker = ImagePicker();

  static Future<PickedImageResult?> pickAndCompress(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (picked == null) return null;

    final file = File(picked.path);
    final ext = p.extension(picked.path).replaceFirst('.', '').toLowerCase();
    final effectiveExt = ext.isEmpty ? 'jpg' : ext;

    if (!AppConstants.allowedImageExtensions.contains(effectiveExt)) {
      throw const ImageValidationException(
        'Format foto harus JPG, PNG, atau WebP.',
      );
    }

    final originalBytes = await file.length();
    if (originalBytes > AppConstants.maxImageSizeBytes) {
      throw const ImageValidationException(
        'Ukuran foto melebihi batas maksimal 5 MB.',
      );
    }

    final tempDir = await getTemporaryDirectory();
    final targetPath = p.join(
      tempDir.path,
      'refind_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );

    XFile? compressed;
    try {
      compressed = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        minWidth: AppConstants.maxImageDimensionPx,
        minHeight: AppConstants.maxImageDimensionPx,
        quality: AppConstants.imageQuality,
        format: CompressFormat.jpeg,
      );
    } catch (_) {
      compressed = null;
    }

    if (compressed == null) {
      return PickedImageResult(file: file, extension: effectiveExt);
    }

    final compressedFile = File(compressed.path);
    final compressedSize = await compressedFile.length();
    if (compressedSize > AppConstants.maxImageSizeBytes) {
      throw const ImageValidationException(
        'Ukuran foto setelah kompresi masih melebihi 5 MB.',
      );
    }

    return PickedImageResult(file: compressedFile, extension: 'jpg');
  }
}
