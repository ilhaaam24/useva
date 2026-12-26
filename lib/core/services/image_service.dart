import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../utils/platform_adaptive.dart';

enum ImageAction { camera, gallery, delete }

class ImageService {
  final ImagePicker _picker;
  final Uuid _uuid;

  ImageService({ImagePicker? picker, Uuid? uuid})
      : _picker = picker ?? ImagePicker(),
        _uuid = uuid ?? const Uuid();

  /// Mengambil foto dari Kamera atau Galeri
  Future<XFile?> pickImage(ImageSource source) async {
    try {
      return await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan foto yang dipilih ke direktori lokal aplikasi (products/images)
  /// Mengembalikan absolute file path yang persisten.
  Future<String> saveProductImage(XFile pickedFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'products', 'images'));

    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final ext = p.extension(pickedFile.path).isNotEmpty
        ? p.extension(pickedFile.path)
        : '.jpg';
    final fileName = 'prod_${_uuid.v4()}$ext';
    final destinationPath = p.join(imagesDir.path, fileName);

    final savedFile = await File(pickedFile.path).copy(destinationPath);
    return savedFile.path;
  }

  /// Menghapus file gambar jika ada di penyimpanan lokal
  Future<void> deleteImage(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  /// Menampilkan pilihan sumber gambar yang adaptif (iOS ActionSheet / Android BottomSheet)
  Future<ImageAction?> showImageSourceDialog(
    BuildContext context, {
    bool hasExistingImage = false,
  }) async {
    final isApple = PlatformAdaptive.isIOS(context);

    if (isApple) {
      return showCupertinoModalPopup<ImageAction>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: const Text('Product Photo'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(ImageAction.camera),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.camera, size: 20),
                  SizedBox(width: 8),
                  Text('Take Photo'),
                ],
              ),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(ImageAction.gallery),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.photo, size: 20),
                  SizedBox(width: 8),
                  Text('Choose from Gallery'),
                ],
              ),
            ),
            if (hasExistingImage)
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.of(ctx).pop(ImageAction.delete),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.trash, size: 20),
                    SizedBox(width: 8),
                    Text('Remove Photo'),
                  ],
                ),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
        ),
      );
    } else {
      return showModalBottomSheet<ImageAction>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take Photo'),
                  onTap: () => Navigator.of(ctx).pop(ImageAction.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from Gallery'),
                  onTap: () => Navigator.of(ctx).pop(ImageAction.gallery),
                ),
                if (hasExistingImage)
                  ListTile(
                    leading: Icon(
                      Icons.delete_outline,
                      color: Theme.of(ctx).colorScheme.error,
                    ),
                    title: Text(
                      'Remove Photo',
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                      ),
                    ),
                    onTap: () => Navigator.of(ctx).pop(ImageAction.delete),
                  ),
              ],
            ),
          ),
        ),
      );
    }
  }
}

