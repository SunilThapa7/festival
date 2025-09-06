import 'dart:typed_data';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

class UploadService {
  UploadService._();
  static final UploadService _instance = UploadService._();
  factory UploadService() => _instance;

  final _client = Supabase.instance.client;

  Future<String> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    String bucket = 'images',
    String folder = 'festivals',
    bool makePublicUrl = true,
  }) async {
    final now = DateTime.now();
    final ext = p.extension(fileName).toLowerCase();
    final mime = lookupMimeType('x$ext') ?? 'application/octet-stream';
    final path = [
      folder,
      '${now.year}-${now.month.toString().padLeft(2, '0')}',
      '${now.millisecondsSinceEpoch}$ext',
    ].join('/');

    await _client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mime, upsert: true),
        );

    if (makePublicUrl) {
      return _client.storage.from(bucket).getPublicUrl(path);
    }
    // Optionally return signed URL; keeping public for admin simplicity
    return _client.storage.from(bucket).getPublicUrl(path);
  }
}
