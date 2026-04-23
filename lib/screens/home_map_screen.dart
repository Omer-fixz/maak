import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/screens/map_screen.dart';

/// الشاشة الرئيسية للخريطة — تجلب role المستخدم من Supabase
/// وتمرر مواقع السائق والعميل للـ MapScreen
class HomeMapScreen extends StatefulWidget {
  const HomeMapScreen({super.key});

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> {
  final _supabase = Supabase.instance.client;

  String _role = 'passenger';
  String? _userId;

  // مثال: مواقع ثابتة — ستُستبدل بـ Realtime من Supabase
  LatLng? _driverLocation;
  LatLng? _clientLocation;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      final profile = await _supabase
          .from('profiles')
          .select('role, current_lat, current_lng')
          .eq('id', user.id)
          .single();

      if (!mounted) return;
      setState(() {
        _userId = user.id;
        _role = profile['role'] as String? ?? 'passenger';

        // إذا السائق عنده موقع محفوظ نعرضه
        final lat = (profile['current_lat'] as num?)?.toDouble();
        final lng = (profile['current_lng'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          if (_role == 'driver') {
            _driverLocation = LatLng(lat, lng);
          } else {
            _clientLocation = LatLng(lat, lng);
          }
        }
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return MapScreen(
      userRole: _role,
      userId: _userId,
      driverLocation: _driverLocation,
      clientLocation: _clientLocation,
    );
  }
}
