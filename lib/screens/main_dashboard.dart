import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/main.dart' show kDevMode;
import 'package:maak/screens/dashboards/admin_dashboard.dart';
import 'package:maak/screens/dashboards/driver_dashboard.dart';
import 'package:maak/screens/dashboards/client_dashboard.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/services/profile_service.dart';

class MainDashboard extends ConsumerStatefulWidget {
  const MainDashboard({super.key});

  @override
  ConsumerState<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends ConsumerState<MainDashboard> {
  @override
  void initState() {
    super.initState();
    if (kDevMode) {
      // Ensure dummy profile exists in DB
      ProfileService().ensureProfileExists();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);

    return profileAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('خطأ: $e')),
      ),
      data: (profile) {
        final role = profile?.userRole ?? 'passenger';
        return _RoleShell(role: role, profile: profile);
      },
    );
  }
}

// ─── Shell يضيف الـ Drawer لكل الـ dashboards ────────────────────────────────

class _RoleShell extends ConsumerWidget {
  final String role;
  final dynamic profile;

  const _RoleShell({required this.role, required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // الـ dashboard المناسب للـ role
    final dashboard = switch (role) {
      'admin'  => const AdminDashboard(),
      'driver' => const DriverDashboard(),
      _        => const ClientDashboard(),
    };

    // في PROD نرجع الـ dashboard مباشرة بدون Drawer
    if (!kDevMode) return dashboard;

    // 🚧 DEV MODE: نلف الـ dashboard بـ Scaffold يحتوي Drawer للتبديل
    return Scaffold(
      // نستخدم Builder عشان نقدر نفتح الـ Drawer من داخل الـ dashboard
      body: Builder(
        builder: (ctx) => Stack(
          children: [
            dashboard,
            // زر فتح الـ Drawer
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: FloatingActionButton.small(
                    heroTag: 'dev_drawer',
                    backgroundColor: Colors.deepPurple,
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                    child: const Icon(Icons.developer_mode_rounded,
                        color: Colors.white, size: 18),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      drawer: _DevDrawer(currentRole: role),
    );
  }
}

// ─── Dev Drawer ───────────────────────────────────────────────────────────────

class _DevDrawer extends ConsumerWidget {
  final String currentRole;
  const _DevDrawer({required this.currentRole});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              color: Colors.deepPurple,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.developer_mode_rounded,
                      color: Colors.white, size: 32),
                  const SizedBox(height: 8),
                  const Text('DEV MODE',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  Text('الدور الحالي: $currentRole',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('تبديل الدور',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textLight,
                      fontSize: 12)),
            ),
            const SizedBox(height: 8),
            _RoleTile(
              role: 'passenger',
              label: 'راكب (Passenger)',
              icon: Icons.person_rounded,
              color: Colors.orange,
              current: currentRole,
              ref: ref,
            ),
            _RoleTile(
              role: 'driver',
              label: 'سائق (Driver)',
              icon: Icons.local_shipping_rounded,
              color: Colors.blue,
              current: currentRole,
              ref: ref,
            ),
            _RoleTile(
              role: 'admin',
              label: 'مدير (Admin)',
              icon: Icons.admin_panel_settings_rounded,
              color: Colors.deepPurple,
              current: currentRole,
              ref: ref,
            ),
            const Divider(height: 32),
            const ListTile(
              leading: Icon(Icons.info_outline_rounded,
                  color: AppTheme.textLight),
              title: Text('هذا الـ Drawer للتطوير فقط',
                  style: TextStyle(
                      fontSize: 12, color: AppTheme.textLight)),
              subtitle: Text(
                  'اضبط kDevMode = false للإنتاج',
                  style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  final String role;
  final String label;
  final IconData icon;
  final Color color;
  final String current;
  final WidgetRef ref;

  const _RoleTile({
    required this.role,
    required this.label,
    required this.icon,
    required this.color,
    required this.current,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = current == role;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor:
            isActive ? color : color.withValues(alpha: 0.15),
        child: Icon(icon,
            color: isActive ? Colors.white : color, size: 20),
      ),
      title: Text(label,
          style: TextStyle(
              fontWeight:
                  isActive ? FontWeight.bold : FontWeight.normal)),
      trailing: isActive
          ? Icon(Icons.check_circle_rounded, color: color)
          : null,
      onTap: () {
        ref.read(devRoleProvider.notifier).state = role;
        // invalidate عشان يعيد بناء الـ profile
        ref.invalidate(currentProfileProvider);
        Navigator.pop(context);
      },
    );
  }
}
