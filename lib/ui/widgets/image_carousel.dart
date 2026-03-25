import 'dart:io';

import 'package:flutter/material.dart';

/// Renders a simple carousel for local or remote product images.
class ImageCarousel extends StatelessWidget {
  const ImageCarousel({super.key, required this.images});

  final List<String> images;

  @override
  /// Builds the image carousel or a placeholder when no images are available.
  Widget build(BuildContext context) {
    if (images.isEmpty) {
      return Container(
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: const Center(child: Text('No product images')),
      );
    }

    return SizedBox(
      height: 220,
      child: PageView.builder(
        itemCount: images.length,
        itemBuilder: (BuildContext context, int index) {
          final String image = images[index];
          return ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: image.startsWith('http')
                ? Image.network(image, fit: BoxFit.cover)
                : Image.file(
                    File(image),
                    fit: BoxFit.cover,
                    errorBuilder:
                        (
                          BuildContext context,
                          Object error,
                          StackTrace? stackTrace,
                        ) {
                          return Container(
                            color: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            child: Center(child: Text(image.split('\\').last)),
                          );
                        },
                  ),
          );
        },
      ),
    );
  }
}
