import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/profile_model.dart';
import 'package:maak/theme/app_theme.dart';

class RoutePreviewScreen extends StatefulWidget {
  final TripModel trip;
  const RoutePreviewScreen({super.key, required this.trip});

  @override
  State<RoutePreviewScreen> createState() => _RoutePreviewScreenState();
}

class _RoutePreviewScreenState extends State<RoutePreviewScreen> {
  ProfileModel? _driverProfile;
  bool _isLoading = true;
  bool _showMap = false;
  String? _selectedPaymentMethod;
  String? _selectedApp;

  // Bypass Auth: Hardcoded UUID for testing
  final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561';
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchDriverData();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _fetchDriverData() async {
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', widget.trip.driverId)
          .single();
      setState(() {
        _driverProfile = ProfileModel.fromJson(data);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching driver data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _bookTrip() async {
    if (_selectedPaymentMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار طريقة الدفع')),
      );
      return;
    }
    if (_selectedPaymentMethod == 'digital' && _selectedApp == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار تطبيق الدفع')),
      );
      return;
    }

    try {
      // Using test ID for Bypass Auth mode
      final userId = _testUserId;

      await Supabase.instance.client.from('bookings').insert({
        'trip_id': widget.trip.id,
        'passenger_id': userId,
        'seats_booked': 1,
        'status': 'pending',
        'payment_method': _selectedPaymentMethod == 'cash' ? 'cash' : 'digital_app',
        'payment_app_name': _selectedApp,
        'client_note': _noteController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال طلب الحجز بنجاح')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في الحجز: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMap = widget.trip.hasCoords;

    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الرحلة')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (hasMap && _showMap)
                  SizedBox(
                    height: 250,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: LatLng(widget.trip.pickupLat!, widget.trip.pickupLng!),
                        initialZoom: 13,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: LatLng(widget.trip.pickupLat!, widget.trip.pickupLng!),
                              child: const Icon(Icons.location_on, color: Colors.green, size: 40),
                            ),
                            Marker(
                              point: LatLng(widget.trip.destLat!, widget.trip.destLng!),
                              child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                            ),
                          ],
                        ),
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: [
                                LatLng(widget.trip.pickupLat!, widget.trip.pickupLng!),
                                LatLng(widget.trip.destLat!, widget.trip.destLng!),
                              ],
                              color: AppTheme.primaryColor,
                              strokeWidth: 4,
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else if (hasMap && !_showMap)
                  Container(
                    height: 150,
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.map_outlined, size: 40, color: Colors.grey),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () => setState(() => _showMap = true),
                          child: const Text('عرض المسار على الخريطة'),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    height: 100,
                    color: Colors.grey.shade100,
                    child: const Center(child: Text('الخريطة غير متوفرة لهذه الرحلة')),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text('من: ${widget.trip.origin}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('إلى: ${widget.trip.destination}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const Divider(height: 32),
                      if (widget.trip.description != null && widget.trip.description!.isNotEmpty) ...[
                        const Text('وصف الرحلة:', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(widget.trip.description!),
                        const SizedBox(height: 16),
                      ],
                      if (widget.trip.meetingPoint != null && widget.trip.meetingPoint!.isNotEmpty) ...[
                        const Text('نقطة التجمع:', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(widget.trip.meetingPoint!),
                        const SizedBox(height: 16),
                      ],
                      const Text('طريقة الدفع:', style: TextStyle(fontWeight: FontWeight.bold)),
                      RadioListTile<String>(
                        title: const Text('نقداً (كاش)'),
                        value: 'cash',
                        groupValue: _selectedPaymentMethod,
                        onChanged: (v) => setState(() {
                          _selectedPaymentMethod = v;
                          _selectedApp = null;
                        }),
                      ),
                      RadioListTile<String>(
                        title: const Text('تطبيق رقمي'),
                        value: 'digital',
                        groupValue: _selectedPaymentMethod,
                        onChanged: (v) => setState(() => _selectedPaymentMethod = v),
                      ),
                      if (_selectedPaymentMethod == 'digital') ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text('اختر التطبيق المتاح لدى السائق:'),
                        ),
                        Wrap(
                          spacing: 10,
                          children: (_driverProfile?.availablePaymentApps ?? [])
                              .where((app) => app != 'cash')
                              .map((app) {
                            final isSelected = _selectedApp == app;
                            return ChoiceChip(
                              label: Text(app),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() => _selectedApp = selected ? app : null);
                              },
                            );
                          }).toList(),
                        ),
                        if (_driverProfile?.availablePaymentApps?.where((a) => a != 'cash').isEmpty ?? true)
                          const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text('السائق لا يقبل تطبيقات رقمية حالياً', style: TextStyle(color: Colors.red)),
                          ),
                      ],
                      const SizedBox(height: 16),
                      const Text('ملاحظة للسائق (اختياري):', style: TextStyle(fontWeight: FontWeight.bold)),
                      TextField(
                        controller: _noteController,
                        decoration: const InputDecoration(
                          hintText: 'مثال: سأنتظرك عند مدخل المستشفى',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: _bookTrip,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('تأكيد الحجز'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
