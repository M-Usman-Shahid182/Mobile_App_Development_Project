import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/supabase_config.dart';

/// Image storage in Supabase. Files live in a bucket; the app keeps only the
/// public URL (later saved with the menu item in Firestore).
class StorageService {
  SupabaseClient get _client => Supabase.instance.client;

  /// Uploads [bytes] and returns the public URL. Throws if the upload fails.
  Future<String> uploadMenuImage({
    required Uint8List bytes,
    required String folder,
    required String extension,
  }) async {
    final ext = extension.toLowerCase();
    // A unique name per upload, so nothing is ever overwritten.
    final path = '$folder/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from(SupabaseConfig.menuBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _mimeType(ext), upsert: false),
        );
    return _client.storage.from(SupabaseConfig.menuBucket).getPublicUrl(path);
  }

  /// Deletes the file behind a public URL. Never throws (best effort).
  Future<void> deleteByUrl(String url) async {
    try {
      final marker = '/object/public/${SupabaseConfig.menuBucket}/';
      final i = url.indexOf(marker);
      if (i < 0) return;
      final path = Uri.decodeComponent(url.substring(i + marker.length));
      await _client.storage.from(SupabaseConfig.menuBucket).remove([path]);
    } catch (_) {
      // A leftover file is harmless; the item itself is already updated.
    }
  }

  String _mimeType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
