import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class ImageUploadService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  static const allowedExtensions = ['jpg', 'jpeg', 'png'];
  static const allowedMimeTypes = ['image/jpg', 'image/jpeg', 'image/png'];

  Future<XFile?> pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1080,
    );
    return file; // Tidak validasi extension di sini
  }

  // Deteksi mime type dari bytes (magic bytes)
  String _detectMimeType(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    return 'unknown';
  }

  Future<String> uploadImage(XFile file, String requestId) async {
    final bytes = await file.readAsBytes();

    // Deteksi dari magic bytes, bukan extension
    final mimeType = _detectMimeType(bytes);

    if (!allowedMimeTypes.contains(mimeType)) {
      throw Exception('Format tidak didukung. Gunakan JPG, JPEG, atau PNG.');
    }

    final ext = mimeType.split('/').last;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final path = 'jole_chats/$requestId/$fileName';

    final ref = _storage.ref().child(path);

    final uploadTask = ref.putData(
      bytes,
      SettableMetadata(contentType: mimeType),
    );

    final snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }
}

final imageUploadServiceInstance = ImageUploadService();
