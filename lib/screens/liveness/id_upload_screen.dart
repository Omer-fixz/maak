import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:maak/screens/liveness/liveness_check_screen.dart';
import 'package:maak/theme/app_theme.dart';

class IdUploadScreen extends StatefulWidget {
  const IdUploadScreen({super.key});

  @override
  State<IdUploadScreen> createState() => _IdUploadScreenState();
}

class _IdUploadScreenState extends State<IdUploadScreen> {
  File? _idImage;
  bool _isUploading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    if (picked != null) setState(() => _idImage = File(picked.path));
  }

  Future<void> _proceed() async {
    if (_idImage == null) return;
    setState(() => _isUploading = true);

    // TODO: رفع صورة الهوية إلى Supabase Storage
    // final bytes = await _idImage!.readAsBytes();
    // await Supabase.instance.client.storage.from('ids').uploadBinary('...', bytes);

    await Future.delayed(const Duration(seconds: 1)); // محاكاة الرفع
    setState(() => _isUploading = false);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LivenessCheckScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.white,
      appBar: AppBar(title: const Text('رفع صورة الهوية')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            const Text(
              'نحتاج إلى صورة واضحة من هويتك الوطنية للتحقق من هويتك',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppTheme.textLight),
            ),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _idImage != null ? AppTheme.primaryColor : Colors.grey.shade300,
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                ),
                child: _idImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(_idImage!, fit: BoxFit.cover),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined, size: 48, color: AppTheme.primaryColor),
                          SizedBox(height: 12),
                          Text('اضغط لالتقاط صورة الهوية', style: TextStyle(color: AppTheme.textLight)),
                        ],
                      ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: (_idImage == null || _isUploading) ? null : _proceed,
              child: _isUploading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: AppTheme.white, strokeWidth: 2))
                  : const Text('متابعة للتحقق من الهوية'),
            ),
          ],
        ),
      ),
    );
  }
}
