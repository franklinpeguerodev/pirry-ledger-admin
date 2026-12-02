import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

enum ProductPhotoAction { camera, gallery, remove }

Future<ProductPhotoAction?> showProductPhotoOptions(
  BuildContext context, {
  required bool canRemove,
}) => showModalBottomSheet<ProductPhotoAction>(
  context: context,
  builder: (context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined),
          title: const Text('Tomar foto'),
          onTap: () => Navigator.pop(context, ProductPhotoAction.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('Elegir de la galería'),
          onTap: () => Navigator.pop(context, ProductPhotoAction.gallery),
        ),
        if (canRemove)
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Quitar foto'),
            onTap: () => Navigator.pop(context, ProductPhotoAction.remove),
          ),
      ],
    ),
  ),
);

Future<XFile?> pickProductPhoto(ProductPhotoAction action) async {
  final file = await ImagePicker().pickImage(
    source: switch (action) {
      ProductPhotoAction.camera => ImageSource.camera,
      ProductPhotoAction.gallery => ImageSource.gallery,
      ProductPhotoAction.remove => throw ArgumentError.value(action),
    },
    maxWidth: 1920,
    imageQuality: 85,
  );
  if (file == null) return null;
  const maxImageBytes = 5 * 1024 * 1024;
  final bytes = await file.length();
  if (bytes > maxImageBytes) {
    final megabytes = (bytes / (1024 * 1024)).toStringAsFixed(1);
    throw FormatException('La imagen pesa $megabytes MB. El límite es 5 MB.');
  }
  return file;
}
