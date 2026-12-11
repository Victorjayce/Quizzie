import 'dart:ui';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

class ImageViewer extends StatelessWidget {
  final ImageProvider imageProvider;
  final String heroTag;

  const ImageViewer({
    super.key,
    required this.imageProvider,
    required this.heroTag,
  });

  static void show(BuildContext context, String imageUrl, String heroTag) {
    _show(context, NetworkImage(imageUrl), heroTag);
  }

  static void showFile(BuildContext context, String imagePath, String heroTag) {
    _show(context, FileImage(File(imagePath)), heroTag);
  }

  static void _show(
    BuildContext context,
    ImageProvider imageProvider,
    String heroTag,
  ) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.transparent, // Handled by BackdropFilter

        transitionDuration: const Duration(
          milliseconds: 800,
        ), // How long it takes to open
        reverseTransitionDuration: const Duration(milliseconds: 800),
        pageBuilder: (_, _, _) =>
            ImageViewer(imageProvider: imageProvider, heroTag: heroTag),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Blurred Background
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(color: Colors.black.withValues(alpha: 0.7)),
              ),
            ),
          ),
          // Dynamic Image
          Center(
            child: Hero(
              tag: heroTag,
              child: InteractiveViewer(
                panEnabled: true,
                boundaryMargin: const EdgeInsets.all(20),
                minScale: 0.5,
                maxScale: 4.0,
                child: Image(
                  image: imageProvider,
                  fit: BoxFit
                      .contain, // This allows any aspect ratio dynamically
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                        if (wasSynchronouslyLoaded || frame != null) {
                          return child;
                        }
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        );
                      },
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 50,
                    );
                  },
                ),
              ),
            ),
          ),
          // Close Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 20,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
