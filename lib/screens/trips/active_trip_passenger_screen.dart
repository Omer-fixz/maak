import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';

class ActiveTripPassengerScreen extends StatefulWidget {
  final String tripId;
  const ActiveTripPassengerScreen({super.key, required this.tripId});

  @override
  State<ActiveTripPassengerScreen> createState() => _ActiveTripPassengerScreenState();
}

class _ActiveTripPassengerScreenState extends State<ActiveTripPassengerScreen>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final _mapController = MapController();

  Map<String, dynamic>? _tripData;
  bool _isLoading = true;
  LatLng? _driverPosition;
  String _eta = 'جاري الحساب...';
  StreamSubscription? _locationSubscription;

  // Animation
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  static const _khartoum = LatLng(15.5007, 32.5599);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.15)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _listenToTrip();
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _pulseCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _listenToTrip() {
    _supabase
        .from('trips')
        .stream(primaryKey: ['id'])
        .eq('id', widget.tripId)
        .listen((data) {
          if (data.isNotEmpty) {
            final trip = data.first;
            if (trip['status'] == 'completed') {
              _showRatingDialog(trip['driver_id']);
            }
            if (_tripData == null) {
               _fetchFullDetails(trip);
            } else {
              setState(() => _tripData!['trip'] = trip);
            }
          }
        });
  }

  Future<void> _fetchFullDetails(Map<String, dynamic> trip) async {
    try {
      final driverDetails = await _supabase
          .from('driver_details')
          .select('*, profiles(full_name, phone, avatar_url)')
          .eq('user_id', trip['driver_id'])
          .single();
      
      setState(() {
        _tripData = {
          'trip': trip,
          'driver': driverDetails,
        };
        _isLoading = false;
      });

      _startTrackingDriver(trip['driver_id']);
    } catch (e) {
      debugPrint('Error fetching details: $e');
      // Still show the screen even if driver_details fails
      setState(() {
        _tripData = {'trip': trip, 'driver': null};
        _isLoading = false;
      });
    }
  }

  void _startTrackingDriver(String driverId) {
    _locationSubscription = _supabase
        .from('driver_locations')
        .stream(primaryKey: ['driver_id'])
        .eq('driver_id', driverId)
        .listen((data) {
          if (data.isNotEmpty) {
            final loc = data.first;
            final lat = (loc['latitude'] as num?)?.toDouble();
            final lng = (loc['longitude'] as num?)?.toDouble();
            if (lat != null && lng != null) {
              _updateDriverMarker(LatLng(lat, lng));
            }
          }
        });
  }

  void _updateDriverMarker(LatLng position) {
    setState(() => _driverPosition = position);
    _mapController.move(position, _mapController.camera.zoom);
    _calculateDummyETA(position);
  }

  void _calculateDummyETA(LatLng driverPos) {
    // In production, use OSRM or similar for real ETA
    setState(() => _eta = '5 دقائق');
  }

  void _showRatingDialog(String driverId) {
    double selectedRating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('تقييم الرحلة', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('كيف كانت تجربتك مع السائق؟'),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) => IconButton(
                  icon: Icon(
                    index < selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: () => setModalState(() => selectedRating = index + 1.0),
                )),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: commentController,
                decoration: InputDecoration(
                  hintText: 'أضف تعليقاً (اختياري)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('تخطي'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _submitRating(driverId, selectedRating, commentController.text);
                if (mounted) Navigator.pop(context);
                if (mounted) Navigator.pushReplacementNamed(context, '/dashboard');
              },
              child: const Text('إرسال'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitRating(String driverId, double rating, String comment) async {
    try {
      await _supabase.from('reviews').insert({
        'driver_id': driverId,
        'passenger_id': _supabase.auth.currentUser!.id,
        'trip_id': widget.tripId,
        'rating': rating,
        'comment': comment,
      });
    } catch (e) {
      debugPrint('Error submitting rating: $e');
    }
  }

  Future<void> _cancelTrip() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الرحلة'),
        content: const Text('هل تريد إلغاء الرحلة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('يجب تسجيل الدخول أولاً');

      await _supabase
          .from('bookings')
          .update({'status': 'cancelled'})
          .eq('trip_id', widget.tripId)
          .eq('passenger_id', userId);

      if (mounted) {
        Navigator.pop(context); // Exit active trip screen
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إلغاء الرحلة بنجاح'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل إلغاء الرحلة: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _callDriver(String phone) async {
    final url = 'tel:$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // Driver marker
    if (_driverPosition != null) {
      markers.add(Marker(
        point: _driverPosition!,
        width: 80,
        height: 80,
        child: ScaleTransition(
          scale: _pulseAnim,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('السائق',
                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.blue.withValues(alpha: 0.4), blurRadius: 12, spreadRadius: 3),
                  ],
                ),
                child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 22),
              ),
            ],
          ),
        ),
      ));
    }

    // Trip start marker
    final trip = _tripData?['trip'];
    if (trip != null) {
      final startLat = (trip['start_lat'] as num?)?.toDouble() ?? (trip['pickup_lat'] as num?)?.toDouble();
      final startLng = (trip['start_lng'] as num?)?.toDouble() ?? (trip['pickup_lng'] as num?)?.toDouble();
      if (startLat != null && startLng != null) {
        markers.add(Marker(
          point: LatLng(startLat, startLng),
          width: 50,
          height: 50,
          child: Icon(Icons.trip_origin_rounded, color: Colors.green.shade600, size: 36,
              shadows: const [Shadow(color: Colors.black26, blurRadius: 6)]),
        ));
      }
    }

    return markers;
  }

  List<Polyline> _buildPolylines() {
    if (_driverPosition == null || _tripData == null) return [];
    final trip = _tripData!['trip'];
    final startLat = (trip['start_lat'] as num?)?.toDouble() ?? (trip['pickup_lat'] as num?)?.toDouble();
    final startLng = (trip['start_lng'] as num?)?.toDouble() ?? (trip['pickup_lng'] as num?)?.toDouble();
    if (startLat == null || startLng == null) return [];

    return [
      Polyline(
        points: [_driverPosition!, LatLng(startLat, startLng)],
        color: AppTheme.primaryColor,
        strokeWidth: 4,
        pattern: const StrokePattern.dotted(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _tripData == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final driver = _tripData!['driver'];
    final profile = driver?['profiles'];
    final trip = _tripData!['trip'];
    final initialCenter = _driverPosition ?? _khartoum;

    return Scaffold(
      appBar: AppBar(title: const Text('الرحلة الحالية')),
      body: Stack(
        children: [
          // ── Flutter Map ──────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 14,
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
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),

          // ── ETA Card ────────────────────────────────────────────────
          Positioned(
            top: 16, left: 16, right: 16,
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الوقت المتوقع للوصول:',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(_eta,
                        style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18)),
                  ],
                ),
              ),
            ),
          ),

          // ── Driver Info Panel ────────────────────────────────────────
          if (profile != null)
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 20, offset: const Offset(0, -4)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle
                    Container(
                      width: 40, height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundImage: profile['avatar_url'] != null
                              ? CachedNetworkImageProvider(profile['avatar_url'])
                              : null,
                          child: profile['avatar_url'] == null
                              ? const Icon(Icons.person, size: 30)
                              : null,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(profile['full_name'] ?? 'السائق',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              if (driver != null)
                                Text(
                                  '${driver['vehicle_type'] ?? ''} • ${driver['license_plate'] ?? ''}',
                                  style: const TextStyle(color: AppTheme.textLight),
                                ),
                            ],
                          ),
                        ),
                        const Column(
                          children: [
                            Icon(Icons.star, color: Colors.amber),
                            Text('4.9', style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        )
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _callDriver(profile['phone'] ?? ''),
                            icon: const Icon(Icons.phone),
                            label: const Text('اتصال'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _cancelTrip,
                            icon: const Icon(Icons.close),
                            label: const Text('إلغاء الرحلة'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            )
        ],
      ),
    );
  }
}
