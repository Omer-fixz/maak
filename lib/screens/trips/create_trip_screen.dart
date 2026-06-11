import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maak/models/trip_model.dart';

class CreateTripScreen extends ConsumerStatefulWidget {
  final TripModel? tripToEdit;
  const CreateTripScreen({super.key, this.tripToEdit});

  @override
  ConsumerState<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends ConsumerState<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  final _seatsController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _meetingPointController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.tripToEdit != null) {
      final t = widget.tripToEdit!;
      _originController.text = t.origin;
      _destinationController.text = t.destination;
      _seatsController.text = t.availableSeats.toString();
      _priceController.text = t.pricePerSeat.toString();
      _descriptionController.text = t.description ?? '';
      _meetingPointController.text = t.meetingPoint ?? '';
      try {
        final dt = DateTime.parse(t.departureTime).toLocal();
        _selectedDate = dt;
        _selectedTime = TimeOfDay.fromDateTime(dt);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _seatsController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _meetingPointController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;
    setState(() {
      _selectedDate = date;
      _selectedTime = time;
    });
  }

  Future<void> _createTrip() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار تاريخ ووقت الرحلة')),
      );
      return;
    }

    // Get Current User ID from Supabase
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب تسجيل الدخول أولاً')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final dt = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      final driverId = currentUser.id;

      final data = {
        'driver_id': driverId,
        'start_location_name': _originController.text.trim(),
        'end_location_name': _destinationController.text.trim(),
        'departure_time': dt.toIso8601String(),
        'available_seats': int.tryParse(_seatsController.text.trim()) ?? 1,
        'price': double.tryParse(_priceController.text.trim()) ?? 0,
        'vehicle_type': 'سيارة',
        'description': _descriptionController.text.trim(),
        'meeting_point': _meetingPointController.text.trim(),
      };

      print('Payload: $data');

      try {
        if (widget.tripToEdit == null) {
          data['status'] = 'active';
          data['created_at'] = DateTime.now().toIso8601String();
          await Supabase.instance.client.from('trips').insert(data);
        } else {
          await Supabase.instance.client.from('trips').update(data).eq('id', widget.tripToEdit!.id);
        }
        print('Trip operation successful');
      } catch (e) {
        print('Supabase Insert/Update Error: $e');
        rethrow;
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.tripToEdit == null ? 'تم إنشاء الرحلة بنجاح' : 'تم تحديث الرحلة بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في إنشاء الرحلة: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.tripToEdit == null ? 'إنشاء رحلة جديدة' : 'تعديل الرحلة')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  TextFormField(
                    controller: _originController,
                    decoration: const InputDecoration(
                      labelText: 'نقطة الانطلاق',
                      prefixIcon: Icon(Icons.my_location),
                    ),
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _destinationController,
                    decoration: const InputDecoration(
                      labelText: 'الوجهة',
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _seatsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'عدد المقاعد',
                            prefixIcon: Icon(Icons.event_seat),
                          ),
                          validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'السعر للمقعد',
                            prefixIcon: Icon(Icons.attach_money),
                          ),
                          validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    leading: const Icon(Icons.access_time),
                    title: Text(
                      _selectedDate == null
                          ? 'اختر تاريخ ووقت الرحلة'
                          : '${_selectedDate!.toLocal().toString().split(' ')[0]} ${_selectedTime!.format(context)}',
                    ),
                    onTap: _pickDateTime,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _meetingPointController,
                    decoration: const InputDecoration(
                      labelText: 'نقطة التجمع (اختياري)',
                      prefixIcon: Icon(Icons.meeting_room),
                      hintText: 'مثال: أمام البوابة الرئيسية للمول',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'وصف الرحلة (اختياري)',
                      prefixIcon: Icon(Icons.description),
                      hintText: 'مثال: سأتوقف للاستراحة مرة واحدة',
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _createTrip,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(widget.tripToEdit == null ? 'إنشاء الرحلة' : 'تحديث الرحلة', style: const TextStyle(fontSize: 18)),
                  ),
                ],
              ),
            ),
    );
  }
}
