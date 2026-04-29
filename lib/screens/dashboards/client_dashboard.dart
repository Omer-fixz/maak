import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/models/user_model.dart';
import 'package:maak/screens/chat_screen.dart';
import 'package:maak/screens/trips/trips_screen.dart';
import 'package:maak/screens/trips/my_trips_screen.dart';
import 'package:maak/screens/profile/edit_profile_screen.dart';
import 'package:maak/screens/profile/payment_methods_screen.dart';
import 'package:maak/theme/app_theme.dart';

class ClientDashboard extends ConsumerStatefulWidget {
  const ClientDashboard({super.key});

  @override
  ConsumerState<ClientDashboard> createState() => _ClientDashboardState();
}

class _ClientDashboardState extends ConsumerState<ClientDashboard> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          TripsScreen(),
          MyTripsScreen(isDriver: false),
          ChatScreen(),
          _ClientProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.search_outlined),
              selectedIcon: Icon(Icons.search_rounded),
              label: 'البحث'),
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

// ── Booking Sheet ─────────────────────────────────────────────────────────────

/// يُستدعى عند طلب رحلة — يعرض خيارات الدفع المتاحة عند السائق
Future<void> showBookingSheet(
  BuildContext context, {
  required String driverId,
  required String tripId,
}) async {
  // جلب وسائل الدفع المتاحة عند السائق
  List<String> driverPayments = ['cash'];
  try {
    final data = await Supabase.instance.client
        .from('profiles')
        .select('available_payment_apps')
        .eq('id', driverId)
        .single();
    driverPayments =
        (data['available_payment_apps'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            ['cash'];
  } catch (_) {}

  if (!context.mounted) return;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _BookingSheet(
      driverPayments: driverPayments,
      tripId: tripId,
    ),
  );
}

class _BookingSheet extends StatefulWidget {
  final List<String> driverPayments;
  final String tripId;

  const _BookingSheet(
      {required this.driverPayments, required this.tripId});

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  String? _selectedPayment;
  bool _isLoading = false;

  Future<void> _confirm() async {
    if (_selectedPayment == null) return;
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.from('bookings').insert({
        'trip_id': widget.tripId,
        'passenger_id':
            Supabase.instance.client.auth.currentUser?.id ?? 'dev-client',
        'payment_type': _selectedPayment,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تأكيد الحجز بنجاح!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableApps = kPaymentApps
        .where((a) => widget.driverPayments.contains(a['id']))
        .toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 24,
        left: 24,
        right: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('اختر طريقة الدفع',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text(
            'هذه هي وسائل الدفع التي يقبلها السائق',
            style: TextStyle(color: AppTheme.textLight, fontSize: 13),
          ),
          const SizedBox(height: 20),
          ...availableApps.map((app) {
            final id    = app['id'] as String;
            final label = app['label'] as String;
            final icon  = app['icon'] as IconData;
            final sel   = _selectedPayment == id;
            return GestureDetector(
              onTap: () => setState(() => _selectedPayment = id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: sel
                      ? AppTheme.primaryColor.withValues(alpha: 0.08)
                      : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel
                        ? AppTheme.primaryColor
                        : Colors.grey.shade200,
                    width: sel ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon,
                        color: sel
                            ? AppTheme.primaryColor
                            : AppTheme.textLight),
                    const SizedBox(width: 12),
                    Text(label,
                        style: TextStyle(
                            fontWeight: sel
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: sel
                                ? AppTheme.primaryColor
                                : AppTheme.textDark)),
                    const Spacer(),
                    if (sel)
                      const Icon(Icons.check_circle_rounded,
                          color: AppTheme.primaryColor),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed:
                (_selectedPayment == null || _isLoading) ? null : _confirm,
            child: _isLoading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('تأكيد الحجز'),
          ),
        ],
      ),
    );
  }
}

// ── Client Profile Tab ────────────────────────────────────────────────────────

class _ClientProfileTab extends ConsumerWidget {
  const _ClientProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: profileAsync.when(
        data: (p) => _buildProfile(context, p),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('خطأ في تحميل البيانات')),
      ),
    );
  }

  Widget _buildProfile(BuildContext context, UserModel? p) {
    return ListView(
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
              Text(p?.fullName ?? 'عميل',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              Text(p?.phone ?? '',
                  style: const TextStyle(color: AppTheme.textLight)),
            ],
          ),
        ),
        const SizedBox(height: 32),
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
            title: const Text('طرق الدفع'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsScreen(isDriver: false)));
            },
          ),
        ),
      ],
    );
  }
}
