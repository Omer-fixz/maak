import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/screens/chat_screen.dart';
import 'package:maak/screens/trips/my_trips_screen.dart';
import 'package:maak/screens/profile/profile_screen.dart';
import 'package:maak/services/location_service.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/screens/trips/create_trip_screen.dart';

class DriverDashboard extends ConsumerStatefulWidget {
  const DriverDashboard({super.key});

  @override
  ConsumerState<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends ConsumerState<DriverDashboard> {
  int _tab = 0;
  bool _isOnline = false;
  final _locationService = LocationService();

  @override
  void dispose() {
    _locationService.stopTracking();
    super.dispose();
  }

  void _toggleOnline(bool value) async {
    setState(() => _isOnline = value);
    if (_isOnline) {
      await _locationService.startTrackingDriver();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أنت الآن متصل وتستقبل الطلبات'), backgroundColor: MashiColors.success),
        );
      }
    } else {
      _locationService.stopTracking();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أنت الآن غير متصل')),
        );
      }
    }
  }

  /// Shows a beautiful exit confirmation dialog
  Future<bool> _showExitDialog() async {
    return await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(Icons.waving_hand_rounded, color: Theme.of(context).colorScheme.primary, size: 32),
              ),
              const SizedBox(height: 20),
              Text('ماشي تطلع؟ 😢', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              Text('لو عندك رحلة قريبة حنتظرك!', style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Theme.of(context).colorScheme.outline),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('أطلع', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('أقعد 💪', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldExit = await _showExitDialog();
        if (shouldExit && mounted) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('كابتن ماشي!'),
        actions: [
          Row(
            children: [
              Text(
                _isOnline ? 'متصل' : 'غير متصل', 
                style: TextStyle(
                  fontSize: 12, 
                  fontWeight: FontWeight.bold,
                  color: _isOnline ? MashiColors.success : Theme.of(context).colorScheme.onSurfaceVariant
                )
              ),
              Switch(
                value: _isOnline,
                onChanged: _toggleOnline,
                thumbColor: const WidgetStatePropertyAll(Colors.white),
                activeColor: MashiColors.success,
              ),
            ],
          )
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [
          MyTripsScreen(isDriver: true),
          ChatScreen(),
          ProfileScreen(),
        ],
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateTripScreen()),
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              child: const Icon(Icons.add_rounded),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
          indicatorColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.directions_car_outlined),
              selectedIcon: Icon(Icons.directions_car_rounded, color: Theme.of(context).colorScheme.primary),
              label: 'رحلاتك',
            ),
            NavigationDestination(
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded, color: Theme.of(context).colorScheme.primary),
              label: 'الرسايل',
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: Theme.of(context).colorScheme.primary),
              label: 'حسابك',
            ),
          ],
        ),
      ),
    ),
    );
  }
}
