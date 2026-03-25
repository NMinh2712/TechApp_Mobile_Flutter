import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Lets the user select multiple local image paths for a product.
class ImagePickerField extends StatelessWidget {
  const ImagePickerField({
    super.key,
    required this.images,
    required this.onChanged,
  });

  final List<String> images;
  final ValueChanged<List<String>> onChanged;

  @override
  /// Builds the image picker list and selection button.
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: images.map((String image) {
            return Chip(
              label: Text(image.split('\\').last),
              onDeleted: () {
                onChanged(
                  images.where((String value) => value != image).toList(),
                );
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final FilePickerResult? result = await FilePicker.platform
                .pickFiles(type: FileType.image, allowMultiple: true);
            if (result == null) {
              return;
            }
            final List<String> picked = result.files
                .map((PlatformFile file) => file.path)
                .whereType<String>()
                .toList();
            onChanged(<String>[...images, ...picked]);
          },
          icon: const Icon(Icons.image_outlined),
          label: const Text('Add images'),
        ),
      ],
    );
  }
}
