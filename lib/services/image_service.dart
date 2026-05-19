import 'dart:io';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/constants.dart';

class ImageService {
  final _supabase = Supabase.instance.client;
  final _picker = ImagePicker();

  late final CloudinaryPublic _cloudinary;

  ImageService() {
    _cloudinary = CloudinaryPublic(
      AppConstants.cloudinaryCloudName,
      'user_assets_preset', // You should create an unsigned upload preset in Cloudinary named 'user_assets_preset'
      cache: false,
    );
  }

  /// Pick an image from gallery or camera
  Future<File?> pickImage({required ImageSource source}) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1080,
      );
      if (image != null) {
        return File(image.path);
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
    return null;
  }

  /// Upload image to Cloudinary and return Secure URL
  /// folder: defaults to 'user_assets'
  /// transformation: f_auto, q_auto (converts to webp and compresses)
  Future<String?> uploadImage(
    File imageFile, [
    String folder = 'user_assets',
    Function(double progress)? onProgress,
  ]) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          imageFile.path,
          folder: folder,
          resourceType: CloudinaryResourceType.Image,
        ),
        onProgress: (count, total) {
          if (onProgress != null) {
            onProgress(count / total);
          }
        },
      );

      // Cloudinary's 'auto' transformation to compress and convert to '.webp'
      // We inject transformations into the secure URL: /upload/v12345/... -> /upload/f_auto,q_auto/v12345/...
      String secureUrl = response.secureUrl;
      if (secureUrl.contains('/upload/')) {
        secureUrl = secureUrl.replaceFirst('/upload/', '/upload/f_auto,q_auto/');
      }

      return secureUrl;
    } catch (e) {
      debugPrint('Error uploading image to Cloudinary: $e');
      return null;
    }
  }

  /// Specialized method to update profile avatar
  Future<bool> updateProfileAvatar(
    File imageFile, {
    Function(double progress)? onProgress,
  }) async {
    try {
      final secureUrl = await uploadImage(imageFile, 'user_assets', onProgress);
      if (secureUrl == null) return false;

      final userId = _supabase.auth.currentUser?.id;
      await _supabase.from('profiles').update({
        'avatar_url': secureUrl,
      }).eq('id', userId!);

      return true;
    } catch (e) {
      debugPrint('Error updating profile avatar: $e');
      return false;
    }
  }

  /// Specialized method to update vehicle images
  Future<bool> updateVehicleImage(
    String vehicleId,
    File imageFile, {
    Function(double progress)? onProgress,
  }) async {
    try {
      final secureUrl = await uploadImage(imageFile, 'vehicles', onProgress);
      if (secureUrl == null) return false;

      await _supabase.from('vehicles').update({
        'image_url': secureUrl,
      }).eq('id', vehicleId);

      return true;
    } catch (e) {
      debugPrint('Error updating vehicle image: $e');
      return false;
    }
  }
}
