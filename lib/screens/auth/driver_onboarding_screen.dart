import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/utils/image_manager.dart';
import 'package:maak/widgets/loading_overlay.dart';
import 'package:maak/theme/app_theme.dart';

class DriverOnboardingScreen extends StatefulWidget {
  const DriverOnboardingScreen({super.key});

  @override
  State<DriverOnboardingScreen> createState() => _DriverOnboardingScreenState();
}

class _DriverOnboardingScreenState extends State<DriverOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vehicleTypeController = TextEditingController();
  final _licensePlateController = TextEditingController();
  final _imageManager = ImageManager();
  final _supabase = Supabase.instance.client;

  File? _idPhoto;
  File? _vehiclePhoto;
  File? _licensePhoto;
  File? _selfiePhoto;
  final bool _isLoading = false;

  Future<void> _pickImage(String type) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: type == 'selfie' ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() {
        if (type == 'id') _idPhoto = File(picked.path);
        if (type == 'vehicle') _vehiclePhoto = File(picked.path);
        if (type == 'license') _licensePhoto = File(picked.path);
        if (type == 'selfie') _selfiePhoto = File(picked.path);
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_idPhoto == null || _vehiclePhoto == null || _licensePhoto == null || _selfiePhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى رفع جميع الصور المطلوبة بما في ذلك صورة السيلفي')),
      );
      return;
    }

    AppLoader.show(context);

    try {
      final userId = _supabase.auth.currentUser!.id;

      // 1. Upload images
      // Private (Supabase): ID, License, Selfie
      final idUrl = await _imageManager.uploadImage(file: _idPhoto!, type: UploadType.private, folder: 'verification_docs');
      final licenseUrl = await _imageManager.uploadImage(file: _licensePhoto!, type: UploadType.private, folder: 'verification_docs');
      final selfieUrl = await _imageManager.uploadImage(file: _selfiePhoto!, type: UploadType.private, folder: 'verification_docs');
      
      // Public (Cloudinary): Vehicle Photo
      final vehicleUrl = await _imageManager.uploadImage(file: _vehiclePhoto!, type: UploadType.public, folder: 'vehicle_assets');

      if (idUrl == null || licenseUrl == null || selfieUrl == null || vehicleUrl == null) {
        throw Exception('فشل في رفع بعض الملفات، يرجى المحاولة مرة أخرى');
      }

      // 2. Save driver details
      await _supabase.from('driver_details').upsert({
        'user_id': userId,
        'vehicle_type': _vehicleTypeController.text,
        'license_plate': _licensePlateController.text,
        'id_photo_url': idUrl,
        'vehicle_photo_url': vehicleUrl,
        'license_photo_url': licenseUrl,
        'selfie_photo_url': selfieUrl,
        'is_approved': false,
      });

      // 3. Update profile verification status
      await _supabase.from('profiles').update({
        'is_verified': false,
      }).eq('id', userId);

      if (mounted) {
        AppLoader.hide();
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('تم تقديم الطلب'),
            content: const Text('سيتم مراجعة بياناتك من قبل الإدارة وتفعيل حسابك قريباً.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/dashboard'),
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      AppLoader.hide();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل بيانات السائق')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'يرجى إكمال البيانات التالية للانضمام كـ كابتن في معاك',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),
                
                TextFormField(
                  controller: _vehicleTypeController,
                  decoration: InputDecoration(
                    labelText: 'نوع السيارة (مثلاً: هيونداي توسان)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _licensePlateController,
                  decoration: InputDecoration(
                    labelText: 'رقم اللوحة',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 30),

                _buildUploadSection('صورة الهوية الوطنية / جواز السفر', _idPhoto, () => _pickImage('id')),
                const SizedBox(height: 16),
                _buildUploadSection('صورة السيلفي (لتطابق الهوية)', _selfiePhoto, () => _pickImage('selfie')),
                const SizedBox(height: 16),
                _buildUploadSection('صورة السيارة', _vehiclePhoto, () => _pickImage('vehicle')),
                const SizedBox(height: 16),
                _buildUploadSection('صورة الرخصه', _licensePhoto, () => _pickImage('license')),
                
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('إرسال الطلب للمراجعة', style: TextStyle(fontSize: 18)),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildUploadSection(String title, File? image, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          child: Container(
            height: 100,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey[50],
            ),
            child: image != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        Image.file(image, fit: BoxFit.cover, width: double.infinity),
                        const Positioned(
                          right: 8, top: 8,
                          child: Icon(Icons.check_circle, color: Colors.green),
                        ),
                      ],
                    ),
                  )
                : const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo, color: AppTheme.primaryColor),
                        Text('اضغط للرفع', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
