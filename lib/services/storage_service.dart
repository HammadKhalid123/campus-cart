import 'dart:io';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_logger.dart';
import '../utils/app_constants.dart';

class StorageService {
  /// Upload a single image to Cloudinary (unsigned preset)
  Future<String> uploadImage({
    required File imageFile,
    required String folder,
    required String fileName,
  }) async {
    return _uploadToCloudinary(
      file: imageFile,
      folder: folder,
      fileName: fileName,
    );
  }

  /// Upload a single video to Cloudinary (unsigned preset)
  Future<String> uploadVideo({
    required File videoFile,
    required String folder,
    required String fileName,
  }) async {
    return _uploadToCloudinary(
      file: videoFile,
      folder: folder,
      fileName: fileName,
    );
  }

  /// Upload multiple image files (kept for existing callers)
  Future<List<String>> uploadMultipleImages({
    required List<File> imageFiles,
    required String folder,
    required String baseFileName,
  }) async {
    return uploadMediaFiles(
      mediaFiles: imageFiles,
      folder: folder,
      baseFileName: baseFileName,
    );
  }

  /// Upload image/video files and return secure URLs
  Future<List<String>> uploadMediaFiles({
    required List<File> mediaFiles,
    required String folder,
    required String baseFileName,
  }) async {
    try {
      final List<String> downloadUrls = [];

      for (int i = 0; i < mediaFiles.length; i++) {
        final fileName = '${baseFileName}_${DateTime.now().millisecondsSinceEpoch}_$i';

        final url = await _uploadToCloudinary(
          file: mediaFiles[i],
          folder: folder,
          fileName: fileName,
        );

        downloadUrls.add(url);
      }

      return downloadUrls;
    } catch (e) {
      throw Exception('Failed to upload media files: $e');
    }
  }

  /// Delete single asset
  /// Note: Cloudinary deletion needs signed server-side API; not supported here.
  Future<void> deleteImage({required String imageUrl}) async {
    throw UnsupportedError(
      'Delete from Cloudinary requires signed backend API. URL: $imageUrl',
    );
  }

  /// Delete multiple assets
  Future<void> deleteMultipleImages({
    required List<String> imageUrls,
  }) async {
    for (final url in imageUrls) {
      await deleteImage(imageUrl: url);
    }
  }

  /// Get download URL
  /// Note: Cloudinary returns download URLs directly from upload response.
  Future<String> getDownloadUrl({
    required String referencePath,
  }) async {
    if (referencePath.startsWith('http://') ||
        referencePath.startsWith('https://')) {
      return referencePath;
    }

    throw UnsupportedError(
      'Cloudinary does not support Firebase-like reference paths on client side.',
    );
  }

  Future<String> _uploadToCloudinary({
    required File file,
    required String folder,
    required String fileName,
  }) async {
    final cloudName = AppConstants.cloudinaryCloudName.trim();
    final preset = AppConstants.cloudinaryUploadPreset.trim();

    if (cloudName.isEmpty || preset.isEmpty) {
      throw Exception('Cloudinary settings missing. Configure .env values.');
    }

    final extension = _extensionOf(file.path);
    final publicId = extension.isEmpty ? fileName : '$fileName.$extension';
    final resourceType = _resourceTypeForExtension(extension);

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = preset
      ..fields['folder'] = folder
      ..fields['public_id'] = publicId
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();
    final data = jsonDecode(responseBody) as Map<String, dynamic>;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final cloudinaryError = data['error']?['message'] ?? 'Unknown error';
      AppLogger.error('Cloudinary upload failed', cloudinaryError);
      throw Exception(
        'Cloudinary upload failed (cloud: $cloudName, preset: $preset): $cloudinaryError',
      );
    }

    final secureUrl = data['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary response missing secure_url.');
    }

    return secureUrl;
  }

  String _resourceTypeForExtension(String extension) {
    const videoExtensions = {
      'mp4',
      'mov',
      'm4v',
      'avi',
      'mkv',
      'webm',
      '3gp',
      'mpeg',
      'mpg',
    };

    if (videoExtensions.contains(extension)) {
      return 'video';
    }

    return 'image';
  }

  String _extensionOf(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == path.length - 1) {
      return '';
    }
    return path.substring(dotIndex + 1).toLowerCase();
  }
}