import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/screens/chat_screen.dart';
import 'package:maak/screens/trips/my_trips_screen.dart';
import 'package:maak/screens/profile/profile_screen.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/services/location_service.dart';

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
          const SnackBar(content: Text('أنت الآن متصل وتستقبل الطلبات'), backgroundColor: Colors.green),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم الكابتن'),
        actions: [
          Row(
            children: [
              Text(_isOnline ? 'متصل' : 'غير متصل', style: TextStyle(fontSize: 12, color: _isOnline ? Colors.green : Colors.grey)),
              Switch(
                value: _isOnline,
                onChanged: _toggleOnline,
                activeThumbColor: Colors.green,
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

// ── Profile Tab removed and replaced by ProfileScreen ──────────────────────────────────────────
