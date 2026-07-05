import 'dart:io';

import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/ui_metrics.dart';

class MediaUploadPanel extends StatelessWidget {
  final List<String> imagePaths;
  final VoidCallback onGalleryTap;
  final VoidCallback onCameraTap;
  final void Function(int index)? onRemoveImage;
  final String emptyHint;
  final bool isBusy;
  final String galleryLabel;
  final String cameraLabel;
  final String? imageCounterText;
  final bool hasVideo;
  final VoidCallback? onRemoveVideo;
  final String videoInfoText;

  const MediaUploadPanel({
    super.key,
    required this.imagePaths,
    required this.onGalleryTap,
    required this.onCameraTap,
    this.onRemoveImage,
    this.emptyHint = 'Tap to add photos',
    this.isBusy = false,
    this.galleryLabel = 'Gallery',
    this.cameraLabel = 'Camera',
    this.imageCounterText,
    this.hasVideo = false,
    this.onRemoveVideo,
    this.videoInfoText = '1 video selected',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 116,
          width: double.infinity,
          decoration: UiMetrics.cardDecoration(
            borderRadius: UiMetrics.mediumBorderRadius,
          ),
          child: imagePaths.isEmpty
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.camera_alt_outlined,
                        color: AppColors.textSecondary, size: 30),
                    const SizedBox(height: 6),
                    Text(
                      emptyHint,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.all(8),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: imagePaths.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final file = File(imagePaths[index]);
                      return Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              file,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          ),
                          if (onRemoveImage != null)
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => onRemoveImage!(index),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  child: const Icon(
                                    Icons.close,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
        ),
        if (hasVideo) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: UiMetrics.cardDecoration(),
            child: Row(
              children: [
                const Icon(Icons.videocam, color: AppColors.textPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    videoInfoText,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                if (onRemoveVideo != null)
                  IconButton(
                    onPressed: onRemoveVideo,
                    icon: const Icon(Icons.close, color: Colors.red),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isBusy ? null : onGalleryTap,
                icon: const Icon(Icons.perm_media_outlined),
                label: Text(galleryLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: const RoundedRectangleBorder(
                    borderRadius: UiMetrics.smallBorderRadius,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isBusy ? null : onCameraTap,
                icon: const Icon(Icons.camera_alt),
                label: Text(cameraLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: const RoundedRectangleBorder(
                    borderRadius: UiMetrics.smallBorderRadius,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (imageCounterText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              imageCounterText!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ),
      ],
    );
  }
}
