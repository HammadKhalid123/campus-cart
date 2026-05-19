import 'dart:io';
import 'package:image_picker/image_picker.dart';

/// Utility class for handling image picker operations
class ImagePickerUtil {
  static final ImagePicker _imagePicker = ImagePicker();

  /// Pick a single image from gallery
  static Future<File?> pickImageFromGallery() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      return pickedFile != null ? File(pickedFile.path) : null;
    } catch (e) {
      throw Exception('Failed to pick image from gallery: $e');
    }
  }

  /// Pick multiple images from gallery
  static Future<List<File>> pickMultipleImagesFromGallery({
    int limit = 3,
  }) async {
    try {
      final pickedFiles = await _imagePicker.pickMultiImage(
        limit: limit,
        imageQuality: 85,
      );
      return pickedFiles.map((file) => File(file.path)).toList();
    } catch (e) {
      throw Exception('Failed to pick multiple images: $e');
    }
  }

  /// Capture image from camera
  static Future<File?> captureImageFromCamera() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      return pickedFile != null ? File(pickedFile.path) : null;
    } catch (e) {
      throw Exception('Failed to capture image from camera: $e');
    }
  }

  /// Get file size in MB
  static Future<double> getFileSizeInMB(File file) async {
    final bytes = await file.length();
    return bytes / (1024 * 1024);
  }

  /// Validate image file
  static Future<bool> isValidImage(File file, {double maxSizeMB = 10}) async {
    try {
      // Check if file exists
      if (!await file.exists()) {
        return false;
      }

      // Check file size
      final sizeMB = await getFileSizeInMB(file);
      if (sizeMB > maxSizeMB) {
        return false;
      }

      // Check file extension
      final validExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
      final extension = file.path.split('.').last.toLowerCase();
      return validExtensions.contains(extension);
    } catch (e) {
      return false;
    }
  }
}
