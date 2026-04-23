import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/screens/home_map_screen.dart';
import 'package:maak/screens/chat_screen.dart';
import 'package:maak/theme/app_theme.dart';

// وسائل الدفع المتاحة في التطبيق
const kPaymentApps = [
  {'id': 'cash',    'label': 'كاش',          'icon': Icons.money},
  {'id': 'bankak',  'label': 'بنكك',          'icon': Icons.account_balance},
  {'id': 'fawry',   'label': 'فوري',          'icon': Icons.payment},
  {'id': 'vodafone','label': 'فودافون كاش',   'icon': Icons.phone_android},
  {'id': 'zain',    'label': 'زين كاش',       'icon': Icons.mobile_friendly},
];

class DriverDashboard extends ConsumerStatefulWidget {
  const DriverDashboard({super.key});

  @override
  ConsumerState<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends ConsumerState<DriverDashboard> {
  int  _tab        = 0;
  bool _isOnline   = false;
  List<String> _selectedPayments = ['cash'];

  void _toggleOnline(bool val) {
    setState(() => _isOnline = val);
    // TODO: تحديث حالة السائق في Supabase
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid != null) {
      Supabase.instance.client
          .from('profiles')
          .update({'is_online': val})
          .eq('id', uid);
    }
  }

  void _togglePayment(String id) {
    setState(() {
      if (_selectedPayments.contains(id)) {
        if (_selectedPayments.length > 1) _selectedPayments.remove(id);
      } else {
        _selectedPayments.add(id);
      }
    });
    // TODO: حفظ في Supabase
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid != null) {
      Supabase.instance.client
          .from('profiles')
          .update({'available_payment_apps': _selectedPayments})
          .eq('id', uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          _MapTab(
            isOnline: _isOnline,
            onToggle: _toggleOnline,
          ),
          _PaymentSettingsTab(
            selected: _selectedPayments,
            onToggle: _togglePayment,
          ),
          const ChatScreen(),
          profileAsync.when(
            data: (p) => _ProfileTab(name: p?.fullName ?? 'سائق'),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Center(child: Text('خطأ')),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map_rounded),
              label: 'الخريطة'),
          NavigationDestination(
              icon: Icon(Icons.payment_outlined),
              selectedIcon: Icon(Icons.payment_rounded),
              label: 'الدفع'),
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded),
              label: 'المحادثات'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'حسابي'),
        ],
      ),
    );
  }
}

// ── Map Tab ───────────────────────────────────────────────────────────────────

class _MapTab extends StatelessWidget {
  final bool isOnline;
  final ValueChanged<bool> onToggle;

  const _MapTab({required this.isOnline, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const HomeMapScreen(),
        // شريط الحالة
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Container(
              margin: const EdgeInsets.all(12),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: isOnline
                    ? Colors.green.shade600
                    : Colors.grey.shade700,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 8,
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isOnline
                            ? Icons.wifi_tethering_rounded
                            : Icons.wifi_tethering_off_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isOnline ? 'أنت متاح الآن' : 'أنت غير متاح',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15),
                      ),
                    ],
                  ),
                  Switch.adaptive(
                    value: isOnline,
                    onChanged: onToggle,
                    activeColor: Colors.white,
                    activeTrackColor: Colors.green.shade300,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Payment Settings Tab ──────────────────────────────────────────────────────

class _PaymentSettingsTab extends StatelessWidget {
  final List<String> selected;
  final ValueChanged<String> onToggle;

  const _PaymentSettingsTab(
      {required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('وسائل الدفع المتاحة')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'اختر وسائل الدفع التي تقبلها من العملاء',
            style: TextStyle(color: AppTheme.textLight, fontSize: 14),
          ),
          const SizedBox(height: 20),
          ...kPaymentApps.map((app) {
            final id       = app['id'] as String;
            final label    = app['label'] as String;
            final icon     = app['icon'] as IconData;
            final isActive = selected.contains(id);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isActive
                        ? AppTheme.primaryColor
                        : Colors.grey.shade200,
                    width: isActive ? 2 : 1,
                  )),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppTheme.primaryColor.withValues(alpha: 0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon,
                      color: isActive
                          ? AppTheme.primaryColor
                          : AppTheme.textLight),
                ),
                title: Text(label,
                    style: TextStyle(
                        fontWeight: isActive
                            ? FontWeight.bold
                            : FontWeight.normal)),
                trailing: Switch.adaptive(
                  value: isActive,
                  onChanged: (_) => onToggle(id),
                  activeColor: AppTheme.primaryColor,
                ),
                onTap: () => onToggle(id),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Profile Tab ───────────────────────────────────────────────────────────────

class _ProfileTab extends StatelessWidget {
  final String name;
  const _ProfileTab({required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 48,
              backgroundColor: AppTheme.accentColor,
              child: Icon(Icons.person, size: 48, color: AppTheme.white),
            ),
            const SizedBox(height: 16),
            Text(name,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold)),
            const Text('سائق معتمد',
                style: TextStyle(color: AppTheme.textLight)),
          ],
        ),
      ),
    );
  }
}
