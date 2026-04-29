import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/screens/chat_screen.dart';
import 'package:maak/screens/trips/my_trips_screen.dart';
import 'package:maak/screens/profile/edit_profile_screen.dart';
import 'package:maak/screens/profile/payment_methods_screen.dart';
import 'package:maak/screens/profile/wallet_screen.dart';
import 'package:maak/theme/app_theme.dart';

class DriverDashboard extends ConsumerStatefulWidget {
  const DriverDashboard({super.key});

  @override
  ConsumerState<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends ConsumerState<DriverDashboard> {
  int  _tab        = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          MyTripsScreen(isDriver: true),
          ChatScreen(),
          _DriverProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.directions_car_outlined),
              selectedIcon: Icon(Icons.directions_car_rounded),
              label: 'رحلاتي'),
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

class _DriverProfileTab extends ConsumerWidget {
  const _DriverProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: profileAsync.when(
        data: (p) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 48,
                    backgroundColor: AppTheme.accentColor,
                    child: Icon(Icons.person, size: 48, color: AppTheme.white),
                  ),
                  const SizedBox(height: 12),
                  Text(p?.fullName ?? 'سائق',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  Text(p?.phone ?? '',
                      style: const TextStyle(color: AppTheme.textLight)),
                  const SizedBox(height: 8),
                  const Text('سائق معتمد',
                      style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_rounded, color: AppTheme.primaryColor),
                title: const Text('المحفظة والرصيد'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen()));
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.edit_rounded, color: AppTheme.primaryColor),
                title: const Text('تعديل الملف الشخصي'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.payment_rounded, color: AppTheme.primaryColor),
                title: const Text('طرق الدفع المتاحة'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsScreen(isDriver: true)));
                },
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('خطأ')),
      ),
    );
  }
}
