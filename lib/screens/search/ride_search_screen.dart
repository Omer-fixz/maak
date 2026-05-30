import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/trip_rating_model.dart';
import 'package:maak/screens/map/route_preview_screen.dart';
import 'package:maak/features/delivery/data/repositories/delivery_providers.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// ── شاشة بحث الرحلات — مستوحاة من Uber/InDrive ──────────────────────────
///
/// خريطة بملء الشاشة + شريط "من → إلى" + قائمة رحلات draggable
class RideSearchScreen extends ConsumerStatefulWidget {
  const RideSearchScreen({super.key});

  @override
  ConsumerState<RideSearchScreen> createState() => _RideSearchScreenState();
}

class _RideSearchScreenState extends ConsumerState<RideSearchScreen>
    with TickerProviderStateMixin {
  final _mapController = MapController();

  // ── State ──────────────────────────────────────────────────────────────────
  LatLng _currentLocation = const LatLng(15.5007, 32.5599); // الخرطوم
  bool _locationLoaded = false;

  // نقاط الاختيار
  LatLng? _pickupPoint;
  LatLng? _dropoffPoint;
  String _pickupName = '';
  String _dropoffName = '';
  bool _selectingPickup = true; // true = بنختار "من"، false = بنختار "إلى"

  // Bottom sheet
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  bool _sheetExpanded = false;

  // Filter
  String _selectedVehicleType = 'الكل';

  // Animation
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.8, end: 1.2)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _initLocation();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _sheetController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return;
      }
      if (perm == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
        _locationLoaded = true;
        _pickupPoint = _currentLocation;
      });
      _mapController.move(_currentLocation, 14);
      _reverseGeocode(_currentLocation, isPickup: true);
    } catch (_) {}
  }

  // ── Reverse Geocoding (Nominatim — مجاني) ─────────────────────────────────
  Future<void> _reverseGeocode(LatLng point, {required bool isPickup}) async {
    try {
      final url = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?lat=${point.latitude}&lon=${point.longitude}&format=json&accept-language=ar');
      final res = await http.get(url, headers: {'User-Agent': 'MaakApp/1.0'});
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final name = data['display_name'] as String? ?? '';
        // اختصار الاسم — أول 3 أجزاء فقط
        final parts = name.split(',');
        final short = parts.take(3).join('،').trim();
        if (mounted) {
          setState(() {
            if (isPickup) {
              _pickupName = short;
            } else {
              _dropoffName = short;
            }
          });
        }
      }
    } catch (_) {}
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    setState(() {
      if (_selectingPickup) {
        _pickupPoint = point;
        _reverseGeocode(point, isPickup: true);
        // تلقائياً نتحول لاختيار "إلى"
        _selectingPickup = false;
      } else {
        _dropoffPoint = point;
        _reverseGeocode(point, isPickup: false);
      }
    });
  }

  // ── Filter ────────────────────────────────────────────────────────────────
  List<TripWithRating> _filterTrips(List<TripModel> trips) {
    return trips.where((t) {
      if (_selectedVehicleType != 'الكل' && t.vehicleType != _selectedVehicleType) {
        return false;
      }
      if (t.status != 'active') return false;
      if (t.availableSeats < 1) return false;

      // لو المستخدم اختار وجهة، نفلتر بالقرب منها
      if (_dropoffPoint != null && t.destLat != null && t.destLng != null) {
        final dist = const Distance().as(
          LengthUnit.Kilometer,
          _dropoffPoint!,
          LatLng(t.destLat!, t.destLng!),
        );
        if (dist > 50) return false; // 50 كم radius
      }
      return true;
    }).map((t) {
      double dist = 0;
      if (_pickupPoint != null && t.pickupLat != null && t.pickupLng != null) {
        dist = const Distance().as(
          LengthUnit.Meter,
          _pickupPoint!,
          LatLng(t.pickupLat!, t.pickupLng!),
        );
      }
      return TripWithRating(trip: t, driverRating: 4.5, distance: dist);
    }).toList()
      ..sort((a, b) => a.distance.compareTo(b.distance));
  }

  // ── Markers ───────────────────────────────────────────────────────────────
  List<Marker> _buildMarkers(List<TripModel> trips) {
    final markers = <Marker>[];

    // موقعي الحالي
    if (_locationLoaded) {
      markers.add(Marker(
        point: _currentLocation,
        width: 52,
        height: 52,
        child: ScaleTransition(
          scale: _pulseAnim,
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.4),
                  blurRadius: 12,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(Icons.my_location_rounded, color: Colors.white, size: 24),
          ),
        ),
      ));
    }

    // نقطة "من"
    if (_pickupPoint != null && _pickupPoint != _currentLocation) {
      markers.add(Marker(
        point: _pickupPoint!,
        width: 60,
        height: 70,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('من', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            Icon(Icons.location_on, color: Colors.green.shade700, size: 36,
                shadows: const [Shadow(color: Colors.black26, blurRadius: 6)]),
          ],
        ),
      ));
    }

    // نقطة "إلى"
    if (_dropoffPoint != null) {
      markers.add(Marker(
        point: _dropoffPoint!,
        width: 60,
        height: 70,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.red.shade700,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('إلى', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            Icon(Icons.location_on, color: Colors.red.shade700, size: 36,
                shadows: const [Shadow(color: Colors.black26, blurRadius: 6)]),
          ],
        ),
      ));
    }

    // markers الرحلات المتاحة
    for (final trip in trips) {
      if (trip.pickupLat != null && trip.pickupLng != null && trip.status == 'active') {
        markers.add(Marker(
          point: LatLng(trip.pickupLat!, trip.pickupLng!),
          width: 44,
          height: 44,
          child: Tooltip(
            message: '${trip.origin} → ${trip.destination}\n${trip.price.toInt()} ج',
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.primaryColor, width: 2),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6),
                ],
              ),
              child: const Icon(Icons.directions_car_rounded, color: AppTheme.primaryColor, size: 18),
            ),
          ),
        ));
      }
    }

    return markers;
  }

  List<Polyline> _buildPolylines() {
    if (_pickupPoint == null || _dropoffPoint == null) return [];
    return [
      Polyline(
        points: [_pickupPoint!, _dropoffPoint!],
        color: AppTheme.primaryColor,
        strokeWidth: 4,
        pattern: const StrokePattern.dotted(),
      ),
    ];
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final tripsAsync = ref.watch(tripsStreamProvider);

    return Scaffold(
      body: Stack(
        children: [
          // ── الخريطة ────────────────────────────────────────────────
          tripsAsync.when(
            data: (trips) => FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation,
                initialZoom: 14,
                onTap: _onMapTap,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'maak.fixz',
                  maxNativeZoom: 19,
                ),
                if (_buildPolylines().isNotEmpty)
                  PolylineLayer(polylines: _buildPolylines()),
                MarkerLayer(markers: _buildMarkers(trips)),
              ],
            ),
            loading: () => Container(
              color: AppTheme.backgroundColor,
              child: const Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Center(child: Text('خطأ: $e')),
          ),

          // ── شريط "من → إلى" في الأعلى ──────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ─ From ─
                    _LocationInputTile(
                      icon: Icons.trip_origin_rounded,
                      iconColor: Colors.green.shade700,
                      hint: 'من أين؟',
                      value: _pickupName,
                      isActive: _selectingPickup,
                      onTap: () => setState(() => _selectingPickup = true),
                      onClear: () => setState(() {
                        _pickupPoint = null;
                        _pickupName = '';
                        _selectingPickup = true;
                      }),
                    ),
                    Divider(height: 1, indent: 56, color: Colors.grey.shade200),
                    // ─ To ─
                    _LocationInputTile(
                      icon: Icons.location_on_rounded,
                      iconColor: Colors.red.shade700,
                      hint: 'إلى أين؟',
                      value: _dropoffName,
                      isActive: !_selectingPickup,
                      onTap: () => setState(() => _selectingPickup = false),
                      onClear: () => setState(() {
                        _dropoffPoint = null;
                        _dropoffName = '';
                        _selectingPickup = false;
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── تعليمات الاختيار (عندما المستخدم بيختار نقطة) ─────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 145,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Container(
                  key: ValueKey(_selectingPickup),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: (_selectingPickup ? Colors.green.shade700 : Colors.red.shade700)
                        .withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.touch_app_rounded, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        _selectingPickup ? 'اضغط على الخريطة لتحديد نقطة الانطلاق' : 'اضغط على الخريطة لتحديد الوجهة',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── أزرار التحكم ─────────────────────────────────────────
          Positioned(
            bottom: _sheetExpanded ? 340 : 200,
            right: 16,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'locate',
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primaryColor,
                  elevation: 4,
                  onPressed: () {
                    if (_locationLoaded) {
                      _mapController.move(_currentLocation, 15);
                    }
                  },
                  child: const Icon(Icons.my_location_rounded),
                ),
                const SizedBox(height: 8),
                // Reset
                if (_pickupPoint != null || _dropoffPoint != null)
                  FloatingActionButton.small(
                    heroTag: 'reset',
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.red,
                    elevation: 4,
                    onPressed: () => setState(() {
                      _pickupPoint = _locationLoaded ? _currentLocation : null;
                      _dropoffPoint = null;
                      _pickupName = '';
                      _dropoffName = '';
                      _selectingPickup = true;
                      if (_locationLoaded) {
                        _reverseGeocode(_currentLocation, isPickup: true);
                      }
                    }),
                    child: const Icon(Icons.restart_alt_rounded),
                  ),
              ],
            ),
          ),

          // ── Filter Chips ───────────────────────────────────────────
          Positioned(
            bottom: _sheetExpanded ? 320 : 175,
            left: 16,
            right: 72,
            child: SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: ['الكل', 'صالون', 'بوكس', 'حافلة'].map((type) {
                  final sel = _selectedVehicleType == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(type, style: TextStyle(
                        color: sel ? Colors.white : AppTheme.textDark,
                        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      )),
                      selected: sel,
                      onSelected: (_) => setState(() => _selectedVehicleType = type),
                      backgroundColor: Colors.white,
                      selectedColor: AppTheme.primaryColor,
                      checkmarkColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // ── Bottom Sheet — قائمة الرحلات ─────────────────────────
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.25,
            minChildSize: 0.12,
            maxChildSize: 0.65,
            snap: true,
            snapSizes: const [0.12, 0.25, 0.65],
            builder: (context, scrollController) {
              return NotificationListener<DraggableScrollableNotification>(
                onNotification: (notif) {
                  final expanded = notif.extent > 0.35;
                  if (expanded != _sheetExpanded) {
                    setState(() => _sheetExpanded = expanded);
                  }
                  return false;
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 16,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: tripsAsync.when(
                    data: (trips) {
                      final filtered = _filterTrips(trips);
                      return CustomScrollView(
                        controller: scrollController,
                        slivers: [
                          // ─ Handle + Header ─
                          SliverToBoxAdapter(
                            child: Column(
                              children: [
                                const SizedBox(height: 10),
                                Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade300,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                                  child: Row(
                                    children: [
                                      Icon(Icons.directions_car_rounded,
                                          color: AppTheme.primaryColor, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${filtered.length} رحلة متاحة',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                      const Spacer(),
                                      TextButton.icon(
                                        onPressed: () {
                                          _sheetController.animateTo(
                                            0.65,
                                            duration: const Duration(milliseconds: 300),
                                            curve: Curves.easeOut,
                                          );
                                        },
                                        icon: const Icon(Icons.expand_less_rounded, size: 18),
                                        label: const Text('عرض الكل', style: TextStyle(fontSize: 12)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // ─ Trip Cards ─
                          if (filtered.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.search_off_rounded, size: 48, color: AppTheme.textLight),
                                    SizedBox(height: 12),
                                    Text('لا توجد رحلات مطابقة',
                                        style: TextStyle(color: AppTheme.textLight, fontSize: 15)),
                                    SizedBox(height: 4),
                                    Text('جرب تغيير الفلتر أو الوجهة',
                                        style: TextStyle(color: AppTheme.textLight, fontSize: 12)),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final item = filtered[index];
                                  return _TripResultCard(
                                    rankedTrip: item,
                                    onTap: () {
                                      // عرض المسار على الخريطة
                                      if (item.trip.hasCoords) {
                                        _mapController.fitCamera(
                                          CameraFit.bounds(
                                            bounds: LatLngBounds(
                                              LatLng(item.trip.pickupLat!, item.trip.pickupLng!),
                                              LatLng(item.trip.destLat!, item.trip.destLng!),
                                            ),
                                            padding: const EdgeInsets.all(60),
                                          ),
                                        );
                                      }
                                    },
                                    onBook: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => RoutePreviewScreen(trip: item.trip),
                                        ),
                                      );
                                    },
                                  );
                                },
                                childCount: filtered.length,
                              ),
                            ),
                        ],
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('خطأ: $e')),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── Location Input Tile ─────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class _LocationInputTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String hint;
  final String value;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _LocationInputTile({
    required this.icon,
    required this.iconColor,
    required this.hint,
    required this.value,
    required this.isActive,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isActive ? iconColor.withValues(alpha: 0.05) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                value.isNotEmpty ? value : hint,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: value.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
                  color: value.isNotEmpty ? AppTheme.textDark : AppTheme.textLight,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (value.isNotEmpty)
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close_rounded, color: Colors.grey.shade400, size: 18),
              ),
            if (isActive)
              Container(
                margin: const EdgeInsets.only(right: 4),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: iconColor,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── Trip Result Card ────────────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class _TripResultCard extends StatelessWidget {
  final TripWithRating rankedTrip;
  final VoidCallback onTap;
  final VoidCallback onBook;

  const _TripResultCard({
    required this.rankedTrip,
    required this.onTap,
    required this.onBook,
  });

  String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.toInt()} م';
    return '${(meters / 1000).toStringAsFixed(1)} كم';
  }

  @override
  Widget build(BuildContext context) {
    final trip = rankedTrip.trip;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Driver avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded, color: AppTheme.primaryColor, size: 28),
                ),
                const SizedBox(width: 12),
                // Route info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.circle, color: Colors.green.shade600, size: 8),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(trip.startLocationName,
                                style: const TextStyle(fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 3),
                        child: Column(
                          children: List.generate(2, (_) => Container(
                            width: 2, height: 4,
                            margin: const EdgeInsets.symmetric(vertical: 1),
                            color: Colors.grey.shade300,
                          )),
                        ),
                      ),
                      Row(
                        children: [
                          Icon(Icons.location_on, color: Colors.red.shade600, size: 10),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(trip.endLocationName,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Price
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${trip.price.toInt()}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const Text('ج.س', style: TextStyle(fontSize: 11, color: AppTheme.textLight)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Bottom row — details + book button
            Row(
              children: [
                _InfoChip(icon: Icons.access_time_rounded, label: trip.departureTime),
                const SizedBox(width: 8),
                _InfoChip(
                    icon: Icons.event_seat_rounded,
                    label: '${trip.availableSeats} مقعد'),
                if (rankedTrip.distance > 0) ...[
                  const SizedBox(width: 8),
                  _InfoChip(
                      icon: Icons.near_me_rounded,
                      label: _formatDistance(rankedTrip.distance)),
                ],
                const Spacer(),
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: onBook,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    child: const Text('احجز'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.textLight),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textLight)),
        ],
      ),
    );
  }
}
