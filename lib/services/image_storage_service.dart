import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Saves ingredient photos in the app's private folder on the device.
/// (Cloud image sync is a planned future enhancement.)
class ImageStorageService {
  final ImagePicker _picker = ImagePicker();

  Future<String?> pickAndSave(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, maxWidth: 1024, imageQuality: 80);
    if (picked == null) return null; // user cancelled

    final docs = await getApplicationDocumentsDirectory();
    final folder = Directory('${docs.path}/ingredient_images');
    if (!await folder.exists()) await folder.create(recursive: true);

    final path = '${folder.path}/img_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await picked.saveTo(path);
    return path;
  }

  Future<void> delete(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Ignore: a missing photo should never block deleting an item.
    }
  }
}
