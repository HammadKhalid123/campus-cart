import 'dart:io';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  PermissionService._();

  static Future<bool> requestGalleryAccess(BuildContext context) async {
    if (!Platform.isAndroid && !Platform.isIOS) return true;

    final permissions = <Permission>[
      Permission.photos,
    ];

    if (Platform.isAndroid) {
      permissions.add(Permission.videos);
    }

    return _requestPermissions(
      context,
      permissions,
      title: 'Gallery permission required',
      message:
          'Photo and storage access is needed to select images and videos from your device.',
    );
  }

  static Future<bool> requestCameraAccess(BuildContext context) async {
    if (!Platform.isAndroid && !Platform.isIOS) return true;

    return _requestPermissions(
      context,
      const [Permission.camera],
      title: 'Camera permission required',
      message: 'Camera access is needed to capture photos and videos.',
    );
  }

  static Future<bool> _requestPermissions(
    BuildContext context,
    List<Permission> permissions, {
    required String title,
    required String message,
  }) async {

    var allGranted = true;
    for (final permission in permissions) {
      final status = await permission.status;
      if (status.isGranted || status.isLimited) {
        continue;
      }

      final result = await permission.request();
      if (result.isGranted || result.isLimited) {
        continue;
      }

      allGranted = false;
      if (context.mounted) {
        await _showPermissionDialog(
          context,
          title: title,
          message: message,
        );
      }

      if (result.isPermanentlyDenied && context.mounted) {
        await openAppSettings();
      }

      break;
    }

    return allGranted;
  }

  static Future<void> _showPermissionDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) async {
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await openAppSettings();
              },
              child: const Text('Open settings'),
            ),
          ],
        );
      },
    );
  }
}