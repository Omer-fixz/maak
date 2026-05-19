import 'dart:io';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/constants.dart';
import 'package:path/path.dart' as p;

enum UploadType { public, private }

class ImageManager {
  final _supabase = Supabase.instance.client;
  late final CloudinaryPublic _cloudinary;

  ImageManager() {
    _cloudinary = CloudinaryPublic(
      AppConstants.cloudinaryCloudName,
      'user_assets_preset',
      cache: false,
    );
  }

  /// Main method to handle storage selection logic
  Future<String?> uploadImage({
    required File file,
    required UploadType type,
    String? folder,
    Function(double progress)? onProgress,
  }) async {
    try {
      // 1. Compress Image
      final compressedFile = await _compressImage(file);
      if (compressedFile == null) return null;

      if (type == UploadType.public) {
        // Public images (Profile, Car Photo) -> Cloudinary
        return await _uploadToCloudinary(compressedFile, folder ?? 'user_assets', onProgress);
      } else {
        // Private Docs (ID, License) -> Supabase Storage
        return await _uploadToSupabase(compressedFile, folder ?? 'verification_docs');
      }
    } catch (e) {
      debugPrint('Upload error: $e');
      return null;
    }
  }

  Future<File?> _compressImage(File file) async {
    final tempDir = await getTemporaryDirectory();
    final targetPath = p.join(tempDir.path, "${DateTime.now().millisecondsSinceEpoch}.webp");

    final result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      quality: 80,
      format: CompressFormat.webp,
    );

    return result != null ? File(result.path) : null;
  }

  Future<String?> _uploadToCloudinary(File file, String folder, Function(double progress)? onProgress) async {
    final response = await _cloudinary.uploadFile(
      CloudinaryFile.fromFile(
        file.path,
        folder: folder,
        resourceType: CloudinaryResourceType.Image,
      ),
      onProgress: (count, total) {
        if (onProgress != null) onProgress(count / total);
      },
    );

    String secureUrl = response.secureUrl;
    if (secureUrl.contains('/upload/')) {
      secureUrl = secureUrl.replaceFirst('/upload/', '/upload/f_auto,q_auto/');
    }
    return secureUrl;
  }

  Future<String?> _uploadToSupabase(File file, String bucket) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return null;

    final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}.webp';
    
    await _supabase.storage.from(bucket).upload(
      fileName,
      file,
      fileOptions: const FileOptions(upsert: true, contentType: 'image/webp'),
    );

    return _supabase.storage.from(bucket).getPublicUrl(fileName);
  }

  // Database updates
  Future<bool> updateProfileAvatar(String url) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      await _supabase.from('profiles').update({'avatar_url': url}).eq('id', userId!);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateDriverDoc(String field, String url) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      await _supabase.from('driver_details').update({field: url}).eq('id', userId!);
      return true;
    } catch (e) {
      return false;
    }
  }
}
