import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_constants.dart';

/// Firebase Storage helper with content-type detection, progress and cleanup.
class StorageService {
  StorageService(this._storage);

  final FirebaseStorage _storage;

  String _contentType(String path) {
    final dot = path.lastIndexOf('.');
    final ext = dot == -1 ? '' : path.substring(dot).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  Future<String> uploadFile({
    required XFile file,
    required String storagePath,
    void Function(double progress)? onProgress,
  }) async {
    final length = await file.length();
    if (length > AppConstants.maxImageBytes) {
      throw const FileTooLargeException();
    }
    final ref = _storage.ref(storagePath);
    final task = ref.putFile(
      File(file.path),
      SettableMetadata(contentType: _contentType(file.path)),
    );
    final completer = Completer<void>();
    late final StreamSubscription<TaskSnapshot> sub;
    sub = task.snapshotEvents.listen(
      (snapshot) {
        if (snapshot.totalBytes > 0 && onProgress != null) {
          onProgress((snapshot.bytesTransferred / snapshot.totalBytes).clamp(0.0, 1.0));
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!completer.isCompleted) completer.completeError(error, stack);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
      cancelOnError: true,
    );
    try {
      await Future.any([completer.future, task]);
      await sub.cancel();
      return await ref.getDownloadURL();
    } catch (_) {
      await sub.cancel();
      // Best-effort cleanup of a partial upload.
      try {
        await ref.delete();
      } catch (_) {}
      rethrow;
    }
  }

  /// Deletes a file referenced by its Firebase Storage download URL.
  Future<void> deleteByUrl(String url) async {
    if (url.trim().isEmpty) return;
    try {
      await _storage.refFromURL(url).delete();
    } catch (_) {
      // Already deleted or not a Storage URL: deletion is best effort.
    }
  }

  Future<void> deleteAll(List<String> urls) async {
    for (final url in urls) {
      await deleteByUrl(url);
    }
  }
}

class FileTooLargeException implements Exception {
  const FileTooLargeException();
  @override
  String toString() => 'Image 5 MB madun badi aahe. Chhoti photo choose kara.';
}
