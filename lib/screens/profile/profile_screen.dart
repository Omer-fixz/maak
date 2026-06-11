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

import 'package:maak/core/providers/theme_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// ── Profile Screen (BlaBlaCar Tabbed Style) ───────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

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
            const SizedBox(height: 8),
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.photo_library, color: Theme.of(context).colorScheme.primary),
              title: const Text('المعرض'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: Icon(Icons.camera_alt, color: Theme.of(context).colorScheme.primary),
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
      if (imageFile == null) return;
      final success = await _imageService.updateProfileAvatar(imageFile);
      if (success) {
        ref.invalidate(currentProfileProvider);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث الصورة بنجاح')));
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
        content: const Text('متأكد إنك عايز تطلع؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('اطلع', style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );

    if (confirm == true) {
      await _supabase.auth.signOut();
      if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          toolbarHeight: 0,
          bottom: TabBar(
            labelColor: Theme.of(context).colorScheme.onSurface,
            unselectedLabelColor: Theme.of(context).hintColor,
            indicatorColor: Theme.of(context).colorScheme.onSurface,
            indicatorWeight: 3,
            labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: 'عنك'),
              Tab(text: 'الحساب'),
            ],
          ),
        ),
        body: profileAsync.when(
          loading: () => Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary)),
          error: (e, _) => Center(child: Text('حصل خطأ: $e')),
          data: (profile) => profile == null
              ? const Center(child: Text('ما لقينا بيانات'))
              : TabBarView(
                  children: [
                    _AboutYouTab(profile: profile, onImageTap: () => _handleImageSelection(profile), isProcessing: _isProcessing),
                    _AccountTab(profile: profile, onLogout: _handleLogout),
                  ],
                ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── About You Tab ───────────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class _AboutYouTab extends StatelessWidget {
  final UserModel profile;
  final VoidCallback onImageTap;
  final bool isProcessing;

  const _AboutYouTab({required this.profile, required this.onImageTap, required this.isProcessing});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header (Avatar + Name)
          Row(
            children: [
              GestureDetector(
                onTap: onImageTap,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
                      backgroundImage: profile.avatarUrl != null ? CachedNetworkImageProvider(profile.avatarUrl!) : null,
                      child: profile.avatarUrl == null ? Icon(Icons.person, size: 50, color: Theme.of(context).hintColor) : null,
                    ),
                    if (isProcessing)
                      const Positioned.fill(
                        child: CircleAvatar(
                          backgroundColor: Colors.black26,
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName ?? 'مستخدم',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text('عضو جديد', style: TextStyle(fontSize: 16, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface),
            ],
          ),
          
          const SizedBox(height: 32),

          // Completion Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface, // light blue tint
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أكمل بيانات حسابك',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                ),
                const SizedBox(height: 8),
                Text(
                  profile.userRole == 'driver' 
                      ? 'ده بيساعد في بناء الثقة، وبيشجع الركاب يسافروا معاك.'
                      : 'ده بيساعد في بناء الثقة، وبيشجع الكباتن يقبلوا طلباتك.',
                  style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurface, height: 1.5),
                ),
                const SizedBox(height: 16),
                Text('0 من 6 مكتملة', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 12),
                Row(
                  children: List.generate(6, (index) => Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: Theme.of(context).dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  )),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: onImageTap,
                  child: Text(
                    'إضافة صورة شخصية',
                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            child: Text(
              'تعديل البيانات الشخصية',
              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          
          const SizedBox(height: 32),
          Divider(color: Theme.of(context).dividerColor),
          const SizedBox(height: 32),

          // Verification Section
          Text(
            'وثق حسابك',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(height: 24),
          _buildVerifyItem(Icons.add, 'توثيق الهوية'),
          _buildVerifyItem(Icons.add, 'تأكيد الإيميل', subtitle: profile.email),
          _buildVerifyItem(Icons.add, 'تأكيد رقم التلفون', subtitle: profile.phone),
        ],
      ),
    );
  }

  Widget _buildVerifyItem(IconData icon, String title, {String? subtitle}) {
    return Builder(
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).colorScheme.primary, width: 1.5),
                ),
                child: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary)),
                  if (subtitle != null && subtitle.isNotEmpty)
                    Text(subtitle, style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.primary)),
                ],
              ),
            ],
          ),
        );
      }
    );
  }
}

// ─── Coming Soon Helper ───────────────────────────────────────────────────────

void _showComingSoon(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('قريباً'),
      content: const Text('هذه الميزة ستكون متوفرة قريباً!'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('حسناً'),
        ),
      ],
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── Account Tab ─────────────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class _AccountTab extends ConsumerWidget {
  final UserModel profile;
  final VoidCallback onLogout;

  const _AccountTab({required this.profile, required this.onLogout});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        _buildListTile(context, 'التقييمات', onTap: () => _showComingSoon(context)),
        if (profile.userRole == 'driver')
          _buildListTile(context, 'الركاب المحفوظين', onTap: () => _showComingSoon(context)),
        Divider(color: Theme.of(context).dividerColor, height: 1),
        
        // Theme Toggle added here
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الوضع الليلي',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Switch(
                value: isDarkMode,
                onChanged: (value) {
                  ref.read(themeProvider.notifier).toggleTheme();
                },
                activeColor: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
        Divider(color: Theme.of(context).dividerColor, height: 1),

        _buildListTile(context, 'تفضيلات التواصل', onTap: () => _showComingSoon(context)),
        _buildListTile(context, 'كلمة المرور', onTap: () => _showComingSoon(context)),
        _buildListTile(context, 'العنوان البريدي', onTap: () => _showComingSoon(context)),
        Divider(color: Theme.of(context).dividerColor, height: 1),
        
        if (profile.userRole == 'driver') ...[
          _buildListTile(context, 'طرق السحب (للسواق)', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen()))),
          _buildListTile(context, 'التحويلات', onTap: () => _showComingSoon(context)),
          Divider(color: Theme.of(context).dividerColor, height: 1),
        ],
        
        _buildListTile(context, 'طرق الدفع', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen()))),
        _buildListTile(context, 'المدفوعات والمستردات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen()))),
        Divider(color: Theme.of(context).dividerColor, height: 1),
        
        _buildListTile(context, 'المساعدة', onTap: () => _showComingSoon(context)),
        _buildListTile(context, 'الشروط والأحكام', onTap: () => _showComingSoon(context)),
        _buildListTile(context, 'حماية البيانات', onTap: () => _showComingSoon(context)),
        Divider(color: Theme.of(context).dividerColor, height: 1),
        
        _buildListTile(context, 'تسجيل الخروج', isDestructive: true, onTap: onLogout),
      ],
    );
  }

  Widget _buildListTile(BuildContext context, String title, {VoidCallback? onTap, bool isDestructive = false}) {
    return InkWell(
      onTap: onTap ?? () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDestructive ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface, size: 24),
          ],
        ),
      ),
    );
  }
}
