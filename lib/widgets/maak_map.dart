import 'dart:async';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter/material.dart' as material show Path;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/user_model.dart';
import 'package:maak/theme/app_theme.dart';

// ─── Tile Cache ───────────────────────────────────────────────────────────────
// MemCacheStore: cache في الذاكرة — بدون dependencies إضافية
// الـ tiles تُخزَّن طوال جلسة التطبيق → لا تُعاد تحميلها عند التمرير
final _tileCache = MemCacheStore();

Future<void> initMapTileCache() async {
  // MemCacheStore لا تحتاج تهيئة — جاهزة تلقائياً
}

// ─── Providers ────────────────────────────────────────────────────────────────

final userLocationProvider    = StateProvider<LatLng?>((ref) => null);
final tripsProvider           = StateProvider<List<TripModel>>((ref) => []);
final locationLoadingProvider = StateProvider<bool>((ref) => true);
final driverLocationsProvider = StateProvider<Map<String, LatLng>>((ref) => {});
final driverProfilesProvider  = StateProvider<Map<String, UserModel>>((ref) => {});

// ─── MaakMap ──────────────────────────────────────────────────────────────────

class MaakMap extends ConsumerStatefulWidget {
  final bool showTrips;
  final String? focusTripId;

  const MaakMap({super.key, this.showTrips = true, this.focusTripId});

  @override
  ConsumerState<MaakMap> createState() => _MaakMapState();
}

class _MaakMapState extends ConsumerState<MaakMap> {
  final _mapController = MapController();
  final _supabase      = Supabase.instance.client;

  static const _khartoum = LatLng(15.5007, 32.5599);

  StreamSubscription<Position>? _posStream;
  RealtimeChannel?              _realtimeChannel;
  bool   _locationError = false;
  bool   _didCenter     = false;
  String _userId        = '';
  String _userRole      = 'client';
  String _userLabel     = 'أنا';

  @override
  void initState() {
    super.initState();
    _loadProfile();
    if (widget.showTrips) _fetchTrips();
  }

  @override
  void dispose() {
    _posStream?.cancel();
    _realtimeChannel?.unsubscribe();
    _mapController.dispose();
    super.dispose();
  }

  // ─── Profile ───────────────────────────────────────────────────────────────

  Future<void> _loadProfile() async {
    final profile = await ref.read(currentProfileProvider.future);
    if (profile == null || !mounted) return;
    setState(() {
      _userId    = profile.id;
      _userRole  = profile.userRole;
      _userLabel = profile.fullName ?? 'User';
    });
    await _initLocation();
    if (_userRole == 'passenger') _subscribeToDrivers();
  }

  // ─── Location ──────────────────────────────────────────────────────────────

  Future<void> _initLocation() async {
    ref.read(locationLoadingProvider.notifier).state = true;

    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Row(children: [
            Icon(Icons.location_off, color: Colors.white),
            SizedBox(width: 8),
            Expanded(child: Text('GPS غير مفعّل — فعّله من الإعدادات')),
          ]),
          backgroundColor: Colors.orange.shade700,
          action: const SnackBarAction(
            label: 'الإعدادات',
            textColor: Colors.white,
            onPressed: Geolocator.openLocationSettings,
          ),
          duration: const Duration(seconds: 6),
        ));
      }
      setState(() => _locationError = true);
      ref.read(locationLoadingProvider.notifier).state = false;
      return;
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('لم يتم منح صلاحية الموقع'),
          backgroundColor: Colors.red,
        ));
      }
      setState(() => _locationError = true);
      ref.read(locationLoadingProvider.notifier).state = false;
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      _onNewPosition(pos);
    } catch (_) {}

    // تحديث كل 10 متر فقط — يقلل الـ redraws على الـ Poco C75
    _posStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen(_onNewPosition, onError: (_) {
      if (mounted) setState(() => _locationError = true);
    });

    ref.read(locationLoadingProvider.notifier).state = false;
  }

  void _onNewPosition(Position pos) {
    if (!mounted) return;
    final latLng = LatLng(pos.latitude, pos.longitude);
    ref.read(userLocationProvider.notifier).state = latLng;
    if (!_didCenter) {
      _mapController.move(latLng, 15);
      _didCenter = true;
    }
    if (_userId.isNotEmpty) _syncLocation(latLng);
  }

  Future<void> _syncLocation(LatLng loc) async {
    try {
      await _supabase.from('profiles').update({
        'current_lat': loc.latitude,
        'current_lng': loc.longitude,
        'last_seen': DateTime.now().toIso8601String(),
      }).eq('id', _userId);
    } catch (_) {}
  }

  // ─── Realtime ──────────────────────────────────────────────────────────────

  void _subscribeToDrivers() {
    _realtimeChannel = _supabase
        .channel('driver_locations')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'role',
            value: 'driver',
          ),
          callback: (payload) {
            final row = payload.newRecord;
            final id  = row['id'] as String?;
            final lat = (row['current_lat'] as num?)?.toDouble();
            final lng = (row['current_lng'] as num?)?.toDouble();
            if (id == null || lat == null || lng == null) return;

            final locs = Map<String, LatLng>.from(
                ref.read(driverLocationsProvider));
            locs[id] = LatLng(lat, lng);
            ref.read(driverLocationsProvider.notifier).state = locs;

            if (!ref.read(driverProfilesProvider).containsKey(id)) {
              final p = UserModel.fromJson({
                'id': id,
                'full_name': row['full_name'],
                'role': 'driver',
                'current_lat': lat,
                'current_lng': lng,
                'created_at': row['created_at'],
              });
              final profiles =
                  Map<String, UserModel>.from(ref.read(driverProfilesProvider));
              profiles[id] = p;
              ref.read(driverProfilesProvider.notifier).state = profiles;
            }
          },
        )
        .subscribe();
  }

  // ─── Trips ─────────────────────────────────────────────────────────────────

  Future<void> _fetchTrips() async {
    try {
      var q = _supabase.from('trips').select();
      q = widget.focusTripId != null
          ? q.eq('id', widget.focusTripId!)
          : q.eq('status', 'active');
      final data = await q;
      if (!mounted) return;
      ref.read(tripsProvider.notifier).state =
          (data as List).map((e) => TripModel.fromJson(e)).toList();
    } catch (_) {}
  }

  // ─── Markers (const children = أقل repaints) ──────────────────────────────

  List<Marker> _buildMarkers(
    LatLng? userLoc,
    List<TripModel> trips,
    Map<String, LatLng> driverLocs,
    Map<String, UserModel> driverProfiles,
  ) {
    final markers = <Marker>[];

    if (userLoc != null) {
      markers.add(Marker(
        point: userLoc,
        width: 90,
        height: 80,
        child: RepaintBoundary(
          child: _NamedPulsingMarker(
            label: _userLabel,
            color: AppTheme.primaryColor,
            icon: _userRole == 'driver'
                ? Icons.local_shipping_rounded
                : Icons.person_pin_circle_rounded,
          ),
        ),
      ));
    }

    if (_userRole == 'client') {
      driverLocs.forEach((id, loc) {
        final label = driverProfiles[id]?.mapLabel ?? 'سائق';
        markers.add(Marker(
          point: loc,
          width: 90,
          height: 80,
          child: RepaintBoundary(
            child: _PinMarker(
              icon: Icons.local_shipping_rounded,
              color: Colors.blue.shade700,
              label: label,
            ),
          ),
        ));
      });
    }

    for (final trip in trips) {
      if (trip.startLat != null && trip.startLng != null) {
        markers.add(Marker(
          point: LatLng(trip.startLat!, trip.startLng!),
          width: 80,
          height: 72,
          child: RepaintBoundary(
            child: _PinMarker(
              icon: Icons.trip_origin_rounded,
              color: Colors.green.shade600,
              label: trip.origin.isNotEmpty ? trip.origin : 'انطلاق',
            ),
          ),
        ));
      }
      if (trip.endLat != null && trip.endLng != null) {
        markers.add(Marker(
          point: LatLng(trip.endLat!, trip.endLng!),
          width: 80,
          height: 72,
          child: RepaintBoundary(
            child: _PinMarker(
              icon: Icons.location_on_rounded,
              color: Colors.red.shade600,
              label: trip.destination.isNotEmpty ? trip.destination : 'وجهة',
            ),
          ),
        ));
      }
    }

    return markers;
  }

  List<Polyline> _buildPolylines(List<TripModel> trips) => trips
      .where((t) =>
          t.startLat != null &&
          t.startLng != null &&
          t.endLat != null &&
          t.endLng != null)
      .map((t) => Polyline(
            points: [
              LatLng(t.startLat!, t.startLng!),
              LatLng(t.endLat!, t.endLng!),
            ],
            color: AppTheme.accentColor.withValues(alpha: 0.75),
            strokeWidth: 3.5,
            pattern: const StrokePattern.dotted(),
          ))
      .toList();

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final userLoc     = ref.watch(userLocationProvider);
    final trips       = ref.watch(tripsProvider);
    final isLoading   = ref.watch(locationLoadingProvider);
    final driverLocs  = ref.watch(driverLocationsProvider);
    final driverProfs = ref.watch(driverProfilesProvider);

    return Stack(
      children: [
        // ── RepaintBoundary يمنع إعادة رسم الـ UI فوق الخريطة ────────────
        RepaintBoundary(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: userLoc ?? _khartoum,
              initialZoom: 14.0,
              interactionOptions:
                  const InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              // ── TileLayer مع Cache ──────────────────────────────────────
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'maak.fixz',
                maxNativeZoom: 19,
                // keepBuffer: يحتفظ بـ 5 tiles حول الـ viewport → تمرير أسرع
                keepBuffer: 5,
                // tileProvider مع cache محلي على الجهاز
                tileProvider: CachedTileProvider(
                  store: _tileCache,
                  maxStale: const Duration(days: 30),
                ),
              ),
              if (trips.isNotEmpty)
                PolylineLayer(polylines: _buildPolylines(trips)),
              // MobileLayerTransformer: يمنع اهتزاز الـ markers أثناء التحريك
              MobileLayerTransformer(
                child: MarkerLayer(
                  markers: _buildMarkers(
                      userLoc, trips, driverLocs, driverProfs),
                  rotate: false,
                ),
              ),
            ],
          ),
        ),

        // ── Loading ───────────────────────────────────────────────────────
        if (isLoading)
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('جاري تحديد موقعك...',
                        style: TextStyle(
                            color: Colors.white, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),

        // ── شريط السائق ───────────────────────────────────────────────────
        if (_userRole == 'driver' && !_locationError)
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_tethering_rounded,
                        color: Colors.greenAccent, size: 16),
                    const SizedBox(width: 8),
                    Text('موقعك يُحدَّث تلقائياً — $_userLabel',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),

        // ── عدد السائقين ──────────────────────────────────────────────────
        if (_userRole == 'client' && driverLocs.isNotEmpty)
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
                  color: Colors.blue.shade700,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.local_shipping_rounded,
                        color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Text('${driverLocs.length} سائق متاح الآن',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),

        // ── أزرار التحكم ──────────────────────────────────────────────────
        Positioned(
          bottom: 100,
          right: 16,
          child: Column(
            children: [
              _MapBtn(
                tag: 'locate',
                icon: Icons.my_location_rounded,
                onTap: () {
                  final loc = ref.read(userLocationProvider);
                  if (loc != null) _mapController.move(loc, 15);
                },
              ),
              const SizedBox(height: 8),
              _MapBtn(
                tag: 'refresh',
                icon: Icons.refresh_rounded,
                onTap: _fetchTrips,
              ),
            ],
          ),
        ),

        // ── عداد الرحلات ──────────────────────────────────────────────────
        if (trips.isNotEmpty)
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
                  Text('${trips.length} رحلة متاحة',
                      style: const TextStyle(
                          color: AppTheme.textDark,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Marker Widgets ───────────────────────────────────────────────────────────

class _NamedPulsingMarker extends StatefulWidget {
  final String label;
  final Color color;
  final IconData icon;
  const _NamedPulsingMarker(
      {required this.label, required this.color, required this.icon});

  @override
  State<_NamedPulsingMarker> createState() => _NamedPulsingMarkerState();
}

class _NamedPulsingMarkerState extends State<_NamedPulsingMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.88, end: 1.12)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                  color: widget.color.withValues(alpha: 0.4), blurRadius: 6)
            ],
          ),
          child: Text(widget.label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
        const SizedBox(height: 2),
        ScaleTransition(
          scale: _scale,
          child: Container(
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(widget.icon,
                color: widget.color,
                size: 40,
                shadows: [
                  Shadow(
                      color: widget.color.withValues(alpha: 0.5),
                      blurRadius: 12)
                ]),
          ),
        ),
      ],
    );
  }
}

class _PinMarker extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  const _PinMarker(
      {required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 10,
                  spreadRadius: 2)
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        CustomPaint(
            size: const Size(12, 6), painter: _TrianglePainter(color)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(8)),
          child: Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = material.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

class _MapBtn extends StatelessWidget {
  final String tag;
  final IconData icon;
  final VoidCallback onTap;
  const _MapBtn(
      {required this.tag, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      heroTag: tag,
      backgroundColor: AppTheme.white,
      foregroundColor: AppTheme.primaryColor,
      elevation: 4,
      onPressed: onTap,
      child: Icon(icon),
    );
  }
}
