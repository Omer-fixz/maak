import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/theme/app_theme.dart';

class MapScreen extends StatefulWidget {
  final String? tripId;
  final String userRole; // 'driver' | 'passenger'
  final String? userId;

  // markers مخصصة: موقع السائق وموقع العميل
  final LatLng? driverLocation;
  final LatLng? clientLocation;

  const MapScreen({
    super.key,
    this.tripId,
    this.userRole = 'passenger',
    this.userId,
    this.driverLocation,
    this.clientLocation,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _supabase = Supabase.instance.client;
  final _mapController = MapController();

  // الخرطوم كـ default
  LatLng _currentLocation = const LatLng(15.5007, 32.5599);
  bool _locationLoaded = false;
  bool _locationError = false;

  List<TripModel> _trips = [];
  bool _tripsLoading = true;

  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    _initLocation();
    _fetchTrips();

    if (widget.userRole == 'driver') {
      _startDriverTracking();
    } else {
      _setupRealtimeTracking();
    }
  }

  Future<void> _initLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationError = true);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _locationError = true);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() => _locationError = true);
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
        _locationLoaded = true;
      });
      _mapController.move(_currentLocation, 15);
    } catch (_) {
      if (mounted) setState(() => _locationError = true);
    }
  }

  void _startDriverTracking() async {
    // Check if trip is active first
    if (widget.tripId != null) {
      final res = await _supabase.from('trips').select('status').eq('id', widget.tripId!).single();
      if (res['status'] != 'active') return;
    }

    _locationUpdateTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) async {
        if (widget.tripId == null) return;
        
        // Double check status before update
        final res = await _supabase.from('trips').select('status').eq('id', widget.tripId!).single();
        if (res['status'] != 'active') {
          _locationUpdateTimer?.cancel();
          return;
        }

        _updateLiveTracking();
      },
    );
  }

  void _setupRealtimeTracking() {
    if (widget.tripId == null) return;
    
    _supabase
        .from('trips')
        .stream(primaryKey: ['id'])
        .eq('id', widget.tripId!)
        .listen((data) {
          if (data.isNotEmpty) {
            final trip = data.first;
            final lat = trip['current_lat'];
            final lng = trip['current_lng'];
            final status = trip['status'];

            if (lat != null && lng != null) {
              final newPos = LatLng(lat, lng);
              _animateMarker(newPos);
            }

            if (status == 'completed' || status == 'cancelled') {
              // Optionally show a message or redirect
            }
          }
        });
  }

  LatLng? _currentDriverPos;
  
  // Animation related
  double _animValue = 0.0;
  LatLng? _oldDriverPos;
  LatLng? _targetDriverPos;
  Timer? _animTimer;

  void _animateMarker(LatLng target) {
    if (_currentDriverPos == null) {
      setState(() => _currentDriverPos = target);
      return;
    }
    
    _oldDriverPos = _currentDriverPos;
    _targetDriverPos = target;
    _animValue = 0.0;
    
    _animTimer?.cancel();
    _animTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      setState(() {
        _animValue += 0.05; // 1 second total animation
        if (_animValue >= 1.0) {
          _currentDriverPos = _targetDriverPos;
          timer.cancel();
        } else {
          final lat = _oldDriverPos!.latitude + (_targetDriverPos!.latitude - _oldDriverPos!.latitude) * _animValue;
          final lng = _oldDriverPos!.longitude + (_targetDriverPos!.longitude - _oldDriverPos!.longitude) * _animValue;
          _currentDriverPos = LatLng(lat, lng);
        }
      });
    });
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _animTimer?.cancel();
    super.dispose();
  }

  Future<void> _updateLiveTracking() async {
    if (widget.tripId == null) return;
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      await _supabase.from('trips').update({
        'current_lat': pos.latitude,
        'current_lng': pos.longitude,
      }).eq('id', widget.tripId!);
    } catch (_) {}
  }

  // ─── Trips ────────────────────────────────────────────────────────────────

  Future<void> _fetchTrips() async {
    try {
      var query = _supabase.from('trips').select();
      if (widget.tripId != null) {
        query = query.eq('id', widget.tripId!);
      } else {
        query = query.eq('status', 'active');
      }
      final data = await query;
      if (!mounted) return;
      setState(() {
        _trips = (data as List).map((e) => TripModel.fromJson(e)).toList();
        _tripsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _tripsLoading = false);
    }
  }

  // ─── Markers ──────────────────────────────────────────────────────────────

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // ① موقع المستخدم الحالي (نابض)
    if (_locationLoaded) {
      markers.add(Marker(
        point: _currentLocation,
        width: 56,
        height: 56,
        child: _PulsingMarker(
          color: AppTheme.primaryColor,
          icon: widget.userRole == 'driver'
              ? Icons.directions_car_rounded
              : Icons.person_pin_circle_rounded,
        ),
      ));
    }

    // ② marker السائق (أزرق)
    if (_currentDriverPos != null) {
      markers.add(Marker(
        point: _currentDriverPos!,
        width: 52,
        height: 52,
        child: _LabeledMarker(
          icon: Icons.directions_car_rounded,
          color: Colors.blue.shade700,
          label: 'السائق (مباشر)',
        ),
      ));
    }

    // ③ marker العميل (برتقالي) — إذا مُرِّر من الخارج
    if (widget.clientLocation != null) {
      markers.add(Marker(
        point: widget.clientLocation!,
        width: 52,
        height: 52,
        child: _LabeledMarker(
          icon: Icons.person_pin_rounded,
          color: Colors.orange.shade700,
          label: 'العميل',
        ),
      ));
    }

    // ④ markers الرحلات من Supabase
    for (final trip in _trips) {
      if (trip.pickupLat != null && trip.pickupLng != null) {
        markers.add(Marker(
          point: LatLng(trip.pickupLat!, trip.pickupLng!),
          width: 44,
          height: 44,
          child: _TripMarker(
            color: Colors.green.shade600,
            icon: Icons.trip_origin_rounded,
            label: trip.origin,
          ),
        ));
      }
      if (trip.destLat != null && trip.destLng != null) {
        markers.add(Marker(
          point: LatLng(trip.destLat!, trip.destLng!),
          width: 44,
          height: 44,
          child: _TripMarker(
            color: Colors.red.shade600,
            icon: Icons.location_on_rounded,
            label: trip.destination,
          ),
        ));
      }
    }

    return markers;
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── الخريطة (OpenStreetMap — مجانية بدون API key) ──────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation,
              initialZoom: 14.0,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'maak.fixz',
                // تخزين مؤقت للتايلز لتحسين الأداء
                maxNativeZoom: 19,
              ),
              if (_trips.isNotEmpty) _buildPolylines(),
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),

          // ── شريط السائق العلوي ─────────────────────────────────────────
          if (widget.userRole == 'driver')
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 8,
                      )
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_tethering_rounded,
                          color: Colors.greenAccent, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'موقعك يُحدَّث كل 10 ثواني',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── رسالة خطأ الموقع ───────────────────────────────────────────
          if (_locationError)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade700,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.location_off, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تعذّر تحديد موقعك — تأكد من تفعيل GPS',
                          style:
                              TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── أزرار التحكم ───────────────────────────────────────────────
          Positioned(
            bottom: 110,
            right: 16,
            child: Column(
              children: [
                // العودة لموقعي
                FloatingActionButton.small(
                  heroTag: 'locate',
                  backgroundColor: AppTheme.white,
                  foregroundColor: AppTheme.primaryColor,
                  elevation: 4,
                  onPressed: () => _mapController.move(_currentLocation, 15),
                  child: const Icon(Icons.my_location_rounded),
                ),
                const SizedBox(height: 8),
                // تحديث الرحلات
                FloatingActionButton.small(
                  heroTag: 'refresh',
                  backgroundColor: AppTheme.white,
                  foregroundColor: AppTheme.primaryColor,
                  elevation: 4,
                  onPressed: () {
                    setState(() => _tripsLoading = true);
                    _fetchTrips();
                  },
                  child: _tripsLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),

          // ── شريط معلومات الرحلات ───────────────────────────────────────
          if (!_tripsLoading && _trips.isNotEmpty)
            Positioned(
              bottom: 24,
              left: 16,
              right: 72,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                    )
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.directions_car_rounded,
                        color: AppTheme.primaryColor, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      '${_trips.length} رحلة متاحة',
                      style: const TextStyle(
                        color: AppTheme.textDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  PolylineLayer _buildPolylines() {
    final polylines = <Polyline>[];
    for (final trip in _trips) {
      if (trip.pickupLat != null &&
          trip.pickupLng != null &&
          trip.destLat != null &&
          trip.destLng != null) {
        polylines.add(Polyline(
          points: [
            LatLng(trip.pickupLat!, trip.pickupLng!),
            LatLng(trip.destLat!, trip.destLng!),
          ],
          color: AppTheme.accentColor.withValues(alpha: 0.8),
          strokeWidth: 3.5,
          pattern: const StrokePattern.dotted(),
        ));
      }
    }
    return PolylineLayer(polylines: polylines);
  }
}

// ─── Marker Widgets ───────────────────────────────────────────────────────────

/// marker نابض للموقع الحالي
class _PulsingMarker extends StatefulWidget {
  final Color color;
  final IconData icon;
  const _PulsingMarker({required this.color, required this.icon});

  @override
  State<_PulsingMarker> createState() => _PulsingMarkerState();
}

class _PulsingMarkerState extends State<_PulsingMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.85, end: 1.15)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _anim,
      child: Icon(
        widget.icon,
        color: widget.color,
        size: 42,
        shadows: const [
          Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 3))
        ],
      ),
    );
  }
}

/// marker رحلة بسيط مع tooltip
class _TripMarker extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  const _TripMarker(
      {required this.color, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Icon(icon, color: color, size: 36, shadows: const [
        Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))
      ]),
    );
  }
}

/// marker مع label نصي تحته (للسائق والعميل)
class _LabeledMarker extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  const _LabeledMarker(
      {required this.color, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 2,
              )
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
