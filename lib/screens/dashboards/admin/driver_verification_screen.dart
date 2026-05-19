import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';

class DriverVerificationScreen extends StatefulWidget {
  const DriverVerificationScreen({super.key});

  @override
  State<DriverVerificationScreen> createState() => _DriverVerificationScreenState();
}

class _DriverVerificationScreenState extends State<DriverVerificationScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _pendingDrivers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPendingDrivers();
  }

  Future<void> _fetchPendingDrivers() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('driver_details')
          .select('*, profiles(full_name, phone)')
          .eq('is_approved', false);
      
      setState(() {
        _pendingDrivers = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching pending drivers: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _approveDriver(Map<String, dynamic> driver) async {
    final DateTime? expiryDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
      helpText: 'حدد تاريخ انتهاء رخصة القيادة',
    );

    if (expiryDate == null) return;

    try {
      final userId = driver['user_id'];
      
      // 1. Update driver_details
      await _supabase.from('driver_details').update({
        'is_approved': true,
        'license_expiry_date': expiryDate.toIso8601String(),
      }).eq('user_id', userId);

      // 2. Update profiles table
      await _supabase.from('profiles').update({
        'user_role': 'driver',
        'is_verified': true,
      }).eq('id', userId);

      // 3. Update Auth metadata
      await _supabase.auth.admin.updateUserById(userId, attributes: AdminUserAttributes(
        userMetadata: {'role': 'driver'}
      ));

      // 4. Trigger Notification
      await _supabase.rpc('notify_user', params: {
        'target_user_id': userId,
        'title': 'تم توثيق حسابك',
        'body': 'تم تفعيل حسابك كشريك في تطبيقنا. يمكنك الآن استقبال الطلبات.'
      });

      _fetchPendingDrivers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم قبول السائق وتوثيق الحساب ✅'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
  }

  Future<void> _rejectDriver(Map<String, dynamic> driver) async {
    final reasonController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('رفض الطلب'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(hintText: 'سبب الرفض (مثلاً: صورة الهوية غير واضحة)'),
          maxLines: 2,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد الرفض', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final userId = driver['user_id'];
        
        // Delete or mark as rejected
        await _supabase.from('driver_details').delete().eq('user_id', userId);

        // Notify user about rejection
        await _supabase.rpc('notify_user', params: {
          'target_user_id': userId,
          'title': 'لم يتم قبول المستندات',
          'body': 'لم يتم قبول المستندات بسبب ${reasonController.text}. يرجى إعادة الرفع لضمان أمان المنصة.'
        });

        _fetchPendingDrivers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم رفض الطلب وإبلاغ السائق')),
          );
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلبات توثيق السائقين')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pendingDrivers.isEmpty
              ? const Center(child: Text('لا توجد طلبات معلقة'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _pendingDrivers.length,
                  itemBuilder: (context, index) {
                    final d = _pendingDrivers[index];
                    final profile = d['profiles'];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ExpansionTile(
                        title: Text(profile?['full_name'] ?? 'مستخدم', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('سيارة: ${d['vehicle_type']} | ${d['license_plate']}'),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('المستندات المرفوعة:', style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(child: _buildImagePreview('صورة الهوية', d['id_photo_url'])),
                                    const SizedBox(width: 8),
                                    Expanded(child: _buildImagePreview('صورة السيلفي', d['selfie_photo_url'])),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(child: _buildImagePreview('صورة السيارة', d['vehicle_photo_url'])),
                                    const SizedBox(width: 8),
                                    Expanded(child: _buildImagePreview('صورة الرخصة', d['license_photo_url'])),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => _approveDriver(d),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                        child: const Text('قبول وتوثيق'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => _rejectDriver(d),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                        child: const Text('رفض الطلب'),
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          )
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildImagePreview(String label, String? url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textLight)),
        const SizedBox(height: 4),
        if (url != null)
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => Dialog(
                  child: InteractiveViewer(child: CachedNetworkImage(imageUrl: url)),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: url,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: Colors.grey[200], child: const Center(child: CircularProgressIndicator())),
              ),
            ),
          )
        else
          const Text('لا توجد صورة', style: TextStyle(color: Colors.red)),
      ],
    );
  }
}
