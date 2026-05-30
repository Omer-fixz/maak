import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/models/user_model.dart';
import 'package:maak/screens/profile/edit_profile_screen.dart';
import 'package:maak/screens/profile/wallet_screen.dart';
import 'package:maak/services/image_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _supabase = Supabase.instance.client;
  final _imageService = ImageService();
  bool _isProcessing = false;

  Future<void> _handleImageSelection(UserModel profile) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('المعرض'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('الكاميرا'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    setState(() => _isProcessing = true);
    
    try {
      final File? imageFile = await _imageService.pickImage(source: source);
      if (imageFile == null) {
        setState(() => _isProcessing = false);
        return;
      }

      final success = await _imageService.updateProfileAvatar(imageFile);
      
      if (success) {
        ref.invalidate(currentProfileProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم تحديث الصورة الشخصية بنجاح')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('فشل تحديث الصورة')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _switchRole(UserModel profile) async {
    final newRole = profile.role == 'driver' ? 'client' : 'driver';
    
    setState(() => _isProcessing = true);
    try {
      await _supabase.from('profiles').update({
        'user_role': newRole,
      }).eq('id', profile.id);

      await _supabase.auth.updateUser(UserAttributes(
        data: {'role': newRole},
      ));

      ref.invalidate(currentProfileProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم التحويل إلى وضع ${newRole == 'driver' ? 'السائق' : 'الراكب'}')),
        );

        // إعادة توجيه للداشبورد الصحيح فوراً
        final route = newRole == 'driver' ? '/driver_dashboard' : '/dashboard';
        Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحويل الدور: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد أنك تريد تسجيل الخروج؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تسجيل خروج', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _supabase.auth.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الملف الشخصي'),
        elevation: 0,
      ),
      body: profileAsync.when(
        data: (profile) => profile == null ? const Center(child: Text('لم يتم العثور على بيانات')) : _buildBody(profile),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('حدث خطأ: $e')),
      ),
    );
  }

  Widget _buildBody(UserModel profile) {
    final bool isDriver = profile.role == 'driver';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          _buildProfileHeader(profile),
          const SizedBox(height: 30),

          _buildSectionHeader('المعلومات الشخصية'),
          _buildSettingsTile(
            icon: Icons.person_outline,
            title: 'تعديل البيانات',
            subtitle: profile.fullName ?? 'غير محدد',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          ),
          _buildSettingsTile(
            icon: Icons.email_outlined,
            title: 'البريد الإلكتروني',
            subtitle: profile.email ?? 'غير محدد',
            onTap: () {},
          ),
          _buildSettingsTile(
            icon: Icons.phone_outlined,
            title: 'رقم الهاتف',
            subtitle: profile.phone ?? 'غير محدد',
            onTap: null,
          ),

          if (isDriver) ...[
            const SizedBox(height: 20),
            _buildSectionHeader('الخدمات المالية'),
            _buildSettingsTile(
              icon: Icons.account_balance_wallet_outlined,
              title: 'المحفظة الرقمية',
              subtitle: 'عرض الرصيد والمعاملات',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())),
            ),
            _buildSettingsTile(
              icon: Icons.add_card_outlined,
              title: 'طلب شحن رصيد',
              subtitle: 'إضافة رصيد عبر إيصال تحويل',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())),
            ),
            _buildSettingsTile(
              icon: Icons.gavel_outlined,
              title: 'دفع الغرامات',
              subtitle: 'مراجعة وتسوية المتأخرات',
              onTap: () {},
            ),
          ],

          const SizedBox(height: 20),
          _buildSectionHeader('الحساب'),
          _buildSettingsTile(
            icon: isDriver ? Icons.person_search_outlined : Icons.drive_eta_outlined,
            title: isDriver ? 'تبديل إلى وضع الراكب' : 'تبديل إلى وضع السائق',
            subtitle: 'تغيير نوع الحساب الحالي',
            onTap: () => _switchRole(profile),
            trailing: Switch(
              value: isDriver,
              onChanged: (_) => _switchRole(profile),
              thumbColor: WidgetStatePropertyAll(AppTheme.primaryColor),
            ),
          ),
          _buildSettingsTile(
            icon: Icons.logout_rounded,
            title: 'تسجيل الخروج',
            textColor: Colors.red,
            iconColor: Colors.red,
            onTap: _handleLogout,
          ),
          
          const SizedBox(height: 40),
          Text(
            'Maak App v1.0.0',
            style: TextStyle(color: AppTheme.textLight.withOpacity(0.5), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(UserModel profile) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.primaryColor, width: 2),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5)),
                ],
              ),
              child: CircleAvatar(
                radius: 60,
                backgroundColor: Colors.grey[200],
                child: ClipOval(
                  child: profile.avatarUrl != null
                      ? CachedNetworkImage(
                          imageUrl: profile.avatarUrl!,
                          placeholder: (context, url) => const CircularProgressIndicator(),
                          errorWidget: (context, url, error) => const Icon(Icons.person, size: 60, color: AppTheme.textLight),
                          fit: BoxFit.cover,
                          width: 120,
                          height: 120,
                        )
                      : const Icon(Icons.person, size: 60, color: AppTheme.textLight),
                ),
              ),
            ),
            if (_isProcessing)
              const Positioned.fill(
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.black26,
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: () => _handleImageSelection(profile),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          profile.fullName ?? 'مستخدم',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textDark),
        ),
        if (profile.role == 'driver')
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified, color: AppTheme.primaryColor, size: 16),
                SizedBox(width: 4),
                Text(
                  'سائق معتمد',
                  style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      color: Colors.grey[100],
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppTheme.textLight,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Color? textColor,
    Color? iconColor,
    Widget? trailing,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? AppTheme.primaryColor).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor ?? AppTheme.primaryColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: textColor ?? AppTheme.textDark,
          fontSize: 16,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 13),
            )
          : null,
      trailing: trailing ?? (onTap != null ? const Icon(Icons.chevron_right, color: AppTheme.textLight) : null),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
    );
  }
}
