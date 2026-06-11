import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/screens/dashboards/admin/driver_management_screen.dart';
import 'package:maak/screens/dashboards/admin/driver_verification_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _supabase = Supabase.instance.client;

  int _totalTrips   = 0;
  int _activeDrivers = 0;
  int _totalClients  = 0;
  bool _loading      = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final trips   = await _supabase.from('trips').select('id');
      final drivers = await _supabase.from('profiles').select('id').eq('user_role', 'driver');
      final clients = await _supabase.from('profiles').select('id').eq('user_role', 'client');
      if (!mounted) return;
      setState(() {
        _totalTrips    = (trips   as List).length;
        _activeDrivers = (drivers as List).length;
        _totalClients  = (clients as List).length;
        _loading       = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('لوحة الإدارة'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _loading = true);
              _loadStats();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.red),
            tooltip: 'تسجيل خروج',
            onPressed: () async {
              // Show confirmation dialog before logging out
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: const Text('تسجيل خروج', style: TextStyle(fontWeight: FontWeight.bold)),
                  content: const Text('هل أنت متأكد أنك تريد تسجيل الخروج من لوحة الإدارة؟'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text('إلغاء', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('خروج', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                await _supabase.auth.signOut();
                if (mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                }
              }
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // ── إحصائيات ──────────────────────────────────────────
                  const Text('نظرة عامة',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _StatCard(
                          label: 'إجمالي الرحلات',
                          value: '$_totalTrips',
                          icon: Icons.directions_car_rounded,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      _StatCard(
                          label: 'السائقون',
                          value: '$_activeDrivers',
                          icon: Icons.local_shipping_rounded,
                          color: Colors.blue.shade600),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StatCard(
                          label: 'العملاء',
                          value: '$_totalClients',
                          icon: Icons.people_rounded,
                          color: Colors.orange.shade600),
                      const SizedBox(width: 12),
                      _StatCard(
                          label: 'الإيرادات',
                          value: '—',
                          icon: Icons.account_balance_wallet_rounded,
                          color: Colors.green.shade600),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // ── إعدادات النظام ────────────────────────────────────
                  const Text('إعدادات النظام',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _SettingsTile(
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'طلبات شحن الرصيد المعلقة',
                    onTap: () {
                      Navigator.pushNamed(context, '/admin_topup_requests');
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.people_outline_rounded,
                    title: 'إدارة السائقين والمخالفات',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DriverManagementScreen()),
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.verified_user_rounded,
                    title: 'طلبات توثيق السائقين',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DriverVerificationScreen()),
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.route_rounded,
                    title: 'إدارة الرحلات',
                    onTap: () {},
                  ),
                  _SettingsTile(
                    icon: Icons.payment_rounded,
                    title: 'إعدادات الدفع',
                    onTap: () {},
                  ),
                  _SettingsTile(
                    icon: Icons.notifications_rounded,
                    title: 'الإشعارات',
                    onTap: () {},
                  ),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 12),
            Text(value,
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color)),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SettingsTile(
      {required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading:
            Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        trailing: Icon(Icons.chevron_right_rounded,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
        onTap: onTap,
      ),
    );
  }
}
