import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:intl/intl.dart';

class AdminTopupRequestsScreen extends StatefulWidget {
  const AdminTopupRequestsScreen({super.key});

  @override
  State<AdminTopupRequestsScreen> createState() => _AdminTopupRequestsScreenState();
}

class _AdminTopupRequestsScreenState extends State<AdminTopupRequestsScreen> {
  final _supabase = Supabase.instance.client;
  bool _isAdmin = false;
  bool _checkingRole = true;

  @override
  void initState() {
    super.initState();
    _checkAdminRole();
  }

  Future<void> _checkAdminRole() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      _redirectToLogin();
      return;
    }

    try {
      final profile = await _supabase
          .from('profiles')
          .select('user_role')
          .eq('id', user.id)
          .single();
      
      if (profile['user_role'] == 'admin') {
        setState(() {
          _isAdmin = true;
          _checkingRole = false;
        });
      } else {
        _redirectToLogin();
      }
    } catch (e) {
      _redirectToLogin();
    }
  }

  void _redirectToLogin() {
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  Future<void> _updateRequestStatus(Map<String, dynamic> request, String newStatus) async {
    final requestId = request['id'];
    final userId = request['user_id'];
    final amount = (request['amount'] as num).toDouble();

    try {
      if (newStatus == 'approved') {
        // 1. Get current balance
        final profile = await _supabase.from('profiles').select('balance').eq('id', userId).single();
        final currentBalance = (profile['balance'] as num?)?.toDouble() ?? 0.0;

        // 2. Update balance and request status
        // Note: In production, this should ideally be done via a Postgres function (RPC) for atomicity
        await _supabase.from('profiles').update({
          'balance': currentBalance + amount
        }).eq('id', userId);
      }

      await _supabase.from('topup_requests').update({'status': newStatus}).eq('id', requestId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(newStatus == 'approved' ? 'تمت الموافقة وتحديث الرصيد' : 'تم رفض الطلب')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في العملية: $e')));
      }
    }
  }

  void _showReceipt(String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('إيصال التحويل'),
              leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ),
            InteractiveViewer(
              child: Image.network(
                url,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
                errorBuilder: (context, error, stackTrace) => const Center(child: Text('فشل تحميل الصورة')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingRole) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isAdmin) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('طلبات شحن الرصيد')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase
            .from('topup_requests')
            .stream(primaryKey: ['id'])
            .eq('status', 'pending')
            .order('created_at'),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final requests = snapshot.data ?? [];
          if (requests.isEmpty) {
            return const Center(child: Text('لا توجد طلبات معلقة حالياً'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final req = requests[index];
              final createdAt = DateTime.tryParse(req['created_at'] ?? '') ?? DateTime.now();
              
              return FutureBuilder(
                future: _supabase.from('profiles').select('full_name, phone').eq('id', req['user_id']).single(),
                builder: (context, profileSnapshot) {
                  final profile = profileSnapshot.data;
                  final name = profile?['full_name'] ?? 'مستخدم مجهول';
                  final phone = profile?['phone'] ?? '';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  Text(phone, style: const TextStyle(color: AppTheme.textLight, fontSize: 14)),
                                ],
                              ),
                              _statusBadge('pending'),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('المبلغ المطلوب', style: TextStyle(color: AppTheme.textLight, fontSize: 12)),
                                  Text('${req['amount']} SDG', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                                ],
                              ),
                              Text(DateFormat('yyyy/MM/dd HH:mm').format(createdAt), style: const TextStyle(color: AppTheme.textLight, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _showReceipt(req['proof_url']),
                                  icon: const Icon(Icons.image_search),
                                  label: const Text('عرض الإيصال'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _updateRequestStatus(req, 'approved'),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                  child: const Text('موافقة'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _updateRequestStatus(req, 'rejected'),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                  child: const Text('رفض'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: const Text('قيد الانتظار', style: TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}
