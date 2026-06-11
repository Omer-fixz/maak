import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/models/trip_model.dart';
import 'package:maak/models/profile_model.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/core/constants.dart';
import 'package:intl/intl.dart';
import 'package:maak/screens/trips/active_trip_passenger_screen.dart';
import 'package:maak/screens/chat_screen.dart';

class RoutePreviewScreen extends StatefulWidget {
  final TripModel trip;
  const RoutePreviewScreen({super.key, required this.trip});

  @override
  State<RoutePreviewScreen> createState() => _RoutePreviewScreenState();
}

class _RoutePreviewScreenState extends State<RoutePreviewScreen> {
  ProfileModel? _driverProfile;
  bool _isLoading = true;
  String? _selectedPaymentMethod;
  String? _selectedApp;

  @override
  void initState() {
    super.initState();
    _fetchDriverData();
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

  Future<void> _showBookingSheet() async {
    List<String> driverPayments = ['cash'];
    if (_driverProfile != null && _driverProfile!.availablePaymentApps != null) {
      driverPayments = _driverProfile!.availablePaymentApps!;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _BookingPaymentSheet(
        driverPayments: driverPayments,
        price: widget.trip.price,
        onConfirm: (method, app) {
          _selectedPaymentMethod = method;
          _selectedApp = app;
          Navigator.pop(context);
          _bookTrip();
        },
      ),
    );
  }

  Future<void> _bookTrip() async {
    if (_selectedPaymentMethod == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary)),
    );

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) throw Exception('يجب تسجيل الدخول أولاً');

      // 1. Insert booking (instant confirmation)
      await Supabase.instance.client.from('bookings').insert({
        'trip_id': widget.trip.id,
        'passenger_id': userId,
        'seats_booked': 1,
        'status': 'confirmed', // Instant booking
        'payment_method': _selectedPaymentMethod == 'cash' ? 'cash' : 'digital_app',
        'payment_app_name': _selectedApp,
        'total_price': widget.trip.price,
      });

      // 2. Deduct available seats from trip
      await Supabase.instance.client.rpc('decrement_seats', params: {
        'trip_id_input': widget.trip.id,
        'seats_count': 1,
      }).catchError((_) async {
        // Fallback: manual update if RPC doesn't exist
        await Supabase.instance.client
            .from('trips')
            .update({'available_seats': widget.trip.availableSeats - 1})
            .eq('id', widget.trip.id);
      });

      if (mounted) {
        Navigator.pop(context); // close loading

        // Show success dialog
        await showDialog(
          context: context,
          barrierColor: Colors.black54,
          builder: (ctx) => Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary, size: 48),
                  ),
                  const SizedBox(height: 20),
                  const Text('تم الحجز بنجاح! 🎉', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.trip.startLocationName} → ${widget.trip.endLocationName}',
                    style: TextStyle(fontSize: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text('حجزك تأكد فوراً ✅', style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.primary)),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (mounted) {
                          Navigator.pushReplacement(context, MaterialPageRoute(
                            builder: (_) => ActiveTripPassengerScreen(tripId: widget.trip.id),
                          ));
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('تمام 👍', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimary)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الحجز: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;

    // ── Parse times from ISO8601 ────────────────────────
    DateTime? depTime;
    DateTime? arrTime;
    try { depTime = DateTime.parse(trip.departureTime); } catch (_) {}
    try { if (trip.arrivalTime != null) arrTime = DateTime.parse(trip.arrivalTime!); } catch (_) {}
    depTime ??= DateTime.now();

    // Calculate duration
    Duration duration;
    if (arrTime != null) {
      duration = arrTime.difference(depTime);
    } else {
      duration = const Duration(hours: 3); // Fallback
      arrTime = depTime.add(duration);
    }

    final timeFormat = DateFormat('hh:mm a', 'ar');
    final depTimeStr = timeFormat.format(depTime);
    final arrTimeStr = timeFormat.format(arrTime);

    final int hours = duration.inHours;
    final int mins = duration.inMinutes.remainder(60);
    final durationStr = hours > 0 ? '${hours}س ${mins}د' : '${mins} دقيقة';

    // Date label
    final now = DateTime.now();
    String dateLabel;
    if (depTime.year == now.year && depTime.month == now.month && depTime.day == now.day) {
      dateLabel = 'اليوم';
    } else if (depTime.year == now.year && depTime.month == now.month && depTime.day == now.day + 1) {
      dateLabel = 'بكرة';
    } else {
      dateLabel = DateFormat('EEEE d MMMM', 'ar').format(depTime);
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded, color: Theme.of(context).colorScheme.onSurface, size: 18),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${trip.startLocationName} → ${trip.endLocationName}',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    children: [
                      // ── Date Title ──────────────────────────────
                      const SizedBox(height: 16),
                      Text(
                        dateLabel,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ── Timeline Section ──────────────────────
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              Text(depTimeStr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                              const SizedBox(height: 4),
                              Text(durationStr, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                              Container(
                                width: 2, height: 40,
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              Text(arrTimeStr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                            ],
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 12, height: 12,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Theme.of(context).colorScheme.primary, width: 3),
                                        color: Theme.of(context).colorScheme.surface,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(trip.startLocationName, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                                          if (trip.meetingPoint != null)
                                            Text(trip.meetingPoint!, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 48),
                                Row(
                                  children: [
                                    Container(
                                      width: 12, height: 12,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(trip.endLocationName, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),
                      Divider(thickness: 1, color: Theme.of(context).dividerColor),
                      const SizedBox(height: 24),

                      // ── Price & Seats ──────────────────────────
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('السعر لكل مقعد', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                                const SizedBox(height: 4),
                                Text(
                                  'SDG ${NumberFormat('#,###').format(trip.price.toInt())}',
                                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.event_seat_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${trip.availableSeats} متاح',
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      Divider(thickness: 8, color: Theme.of(context).colorScheme.surfaceContainer),
                      const SizedBox(height: 24),

                      // ── Driver Profile ──────────────────────────
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          // TODO: Navigate to driver profile
                        },
                        child: Row(
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
                                  backgroundImage: (_driverProfile?.avatarUrl != null)
                                      ? NetworkImage(_driverProfile!.avatarUrl!)
                                      : null,
                                  child: (_driverProfile?.avatarUrl == null)
                                      ? Icon(Icons.person, size: 30, color: Theme.of(context).hintColor)
                                      : null,
                                ),
                                Positioned(
                                  bottom: 0, right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, shape: BoxShape.circle),
                                    child: Icon(Icons.verified, color: Theme.of(context).colorScheme.primary, size: 18),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _driverProfile?.fullName ?? 'كابتن',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded, color: Colors.orange, size: 16),
                                      const SizedBox(width: 4),
                                      Text('4.8', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                                      Text(' · عضو منذ 2024', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: Theme.of(context).hintColor),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // ── Features List ──────────────────────────
                      _buildFeatureRow(Icons.flash_on_rounded, 'حجز فوري — حجزك بيتأكد تلقائياً', highlight: true),
                      if (trip.hasAc)
                        _buildFeatureRow(Icons.ac_unit_rounded, 'السيارة مكيّفة ❄️', highlight: true),
                      _buildFeatureRow(Icons.verified_user_outlined, 'حساب السائق موثق'),
                      _buildFeatureRow(Icons.event_seat_rounded, '${trip.availableSeats} مقاعد متاحة'),
                      if (trip.notes != null && trip.notes!.isNotEmpty)
                        _buildFeatureRow(Icons.notes_rounded, trip.notes!),
                      if (trip.description != null && trip.description!.isNotEmpty)
                        _buildFeatureRow(Icons.info_outline_rounded, trip.description!),

                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'من خلال الحجز أنت توافق على شروط الاستخدام. الكابتن مسؤول تماماً عن سلامة هذه الرحلة.',
                          style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor, height: 1.6),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),

                // ── Sticky Bottom Bar ─────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    boxShadow: [BoxShadow(color: Theme.of(context).shadowColor.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -4))],
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => ChatDetailScreen(
                                  isDriver: false,
                                  recipientId: widget.trip.driverId,
                                  recipientName: _driverProfile?.fullName ?? 'الكابتن',
                                ),
                              ));
                            },
                            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                            label: const Text('تواصل', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Theme.of(context).colorScheme.primary,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: trip.availableSeats > 0 ? _showBookingSheet : null,
                            icon: const Icon(Icons.bolt_rounded, size: 22),
                            label: Text(
                              trip.availableSeats > 0 ? 'احجز الآن' : 'مافي مقاعد',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).colorScheme.onPrimary,
                              disabledBackgroundColor: Theme.of(context).disabledColor,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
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

  Widget _buildFeatureRow(IconData icon, String text, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: highlight ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1) : Theme.of(context).colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: highlight ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 15,
                  color: highlight ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                  fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ── Booking Payment Sheet ───────────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════════════════

class _BookingPaymentSheet extends StatefulWidget {
  final List<String> driverPayments;
  final double price;
  final Function(String method, String? app) onConfirm;

  const _BookingPaymentSheet({required this.driverPayments, required this.price, required this.onConfirm});

  @override
  State<_BookingPaymentSheet> createState() => _BookingPaymentSheetState();
}

class _BookingPaymentSheetState extends State<_BookingPaymentSheet> {
  String? _selectedPayment;

  @override
  Widget build(BuildContext context) {
    final availableApps = AppConstants.kPaymentApps
        .where((a) => widget.driverPayments.contains(a['id']))
        .toList();

    // Always show cash option
    final hasCash = availableApps.any((a) => a['id'] == 'cash');

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 24, left: 24, right: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 24),
          Text('طريقة الدفع', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 8),
          Text(
            'المبلغ: SDG ${NumberFormat('#,###').format(widget.price.toInt())}',
            style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),

          // Cash option (always available)
          if (!hasCash)
            _buildPaymentOption('cash', 'كاش (عند الركوب)', Icons.money_rounded),

          ...availableApps.map((app) {
            final id    = app['id'] as String;
            final label = app['label'] as String;
            final icon  = app['icon'] as IconData;
            return _buildPaymentOption(id, label, icon);
          }),

          const SizedBox(height: 24),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _selectedPayment == null ? null : () {
                final method = _selectedPayment == 'cash' ? 'cash' : 'digital';
                final app = _selectedPayment == 'cash' ? null : _selectedPayment;
                widget.onConfirm(method, app);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                disabledBackgroundColor: Theme.of(context).disabledColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('تأكيد الحجز ⚡', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(String id, String label, IconData icon) {
    final sel = _selectedPayment == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedPayment = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: sel ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.05) : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outline, width: sel ? 2 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: sel ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant, size: 24),
            const SizedBox(width: 16),
            Text(label, style: TextStyle(fontSize: 16, fontWeight: sel ? FontWeight.bold : FontWeight.normal, color: sel ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface)),
            const Spacer(),
            if (sel) Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary),
          ],
        ),
      ),
    );
  }
}
