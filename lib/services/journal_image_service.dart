import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Web attachments live inside the encrypted journal entry, so they survive
/// reloads without relying on temporary browser blob URLs.
Future<String> saveJournalImage(XFile image) async {
  if (kIsWeb) {
    return Uri.dataFromBytes(
      await image.readAsBytes(),
      mimeType: image.mimeType ?? 'image/jpeg',
    ).toString();
  }

  final directory = await getApplicationDocumentsDirectory();
  final path =
      '${directory.path}/${DateTime.now().microsecondsSinceEpoch}_${image.name}';
  await image.saveTo(path);
  return path;
}

Future<Uint8List> loadJournalImage(String path) async {
  final uri = Uri.tryParse(path);
  if (uri?.scheme == 'data') {
    return uri!.data!.contentAsBytes();
  }
  return XFile(path).readAsBytes();
}
