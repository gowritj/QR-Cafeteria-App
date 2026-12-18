import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProductImageRepository {
  ProductImageRepository(this._storage);

  final FirebaseStorage _storage;

  Future<String> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    if (bytes.isEmpty || bytes.length >= 10 * 1024 * 1024) {
      throw const FormatException(
        'Product images must be non-empty and smaller than 10 MB.',
      );
    }
    if (!contentType.startsWith('image/')) {
      throw const FormatException('Product images must be image files.');
    }

    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : 'jpg';
    final safeExtension = RegExp(r'^[a-z0-9]{1,8}$').hasMatch(extension)
        ? extension
        : 'jpg';
    final storageRef = _storage
        .ref()
        .child('products')
        .child('${DateTime.now().microsecondsSinceEpoch}.$safeExtension');
    final snapshot = await storageRef.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return snapshot.ref.getDownloadURL();
  }
}

final productImageRepositoryProvider = Provider<ProductImageRepository>((ref) {
  return ProductImageRepository(FirebaseStorage.instance);
});
