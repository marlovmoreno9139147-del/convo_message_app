import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_text_styles.dart';

Future<void> showFullScreenImageViewer(
  BuildContext context, {
  String? imageUrl,
  Uint8List? localBytes,
  String? heroTag,
  String caption = '',
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => FullScreenImageViewer(
        imageUrl: imageUrl,
        localBytes: localBytes,
        heroTag: heroTag,
        caption: caption,
      ),
    ),
  );
}

class FullScreenImageViewer extends StatelessWidget {
  const FullScreenImageViewer({
    super.key,
    this.imageUrl,
    this.localBytes,
    this.heroTag,
    this.caption = '',
  });

  final String? imageUrl;
  final Uint8List? localBytes;
  final String? heroTag;
  final String caption;

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (localBytes != null) {
      image = Image.memory(localBytes!, fit: BoxFit.contain);
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      image = Image.network(
        imageUrl!,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        },
        errorBuilder: (_, _, _) => const Center(
          child: Icon(
            Icons.broken_image_rounded,
            color: Colors.white70,
            size: 48,
          ),
        ),
      );
    } else {
      image = const Center(
        child: Icon(Icons.image_outlined, color: Colors.white70, size: 48),
      );
    }

    if (heroTag != null && heroTag!.isNotEmpty) {
      image = Hero(tag: heroTag!, child: image);
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: image,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.topRight,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ),
          ),
          if (caption.trim().isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Text(
                    caption,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
