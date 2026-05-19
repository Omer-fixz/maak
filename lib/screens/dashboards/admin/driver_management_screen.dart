import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/screens/dashboards/admin/driver_finance_screen.dart';
import 'package:intl/intl.dart';

class DriverManagementScreen extends StatefulWidget {
  const DriverManagementScreen({super.key});

  @override
  State<DriverManagementScreen> createState() => _DriverManagementScreenState();
}

class _DriverManagementScreenState extends State<DriverManagementScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _drivers = [];
  List<Map<String, dynamic>> _recentPenalties = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Fetch drivers based on search
      var driverQuery = _supabase.from('profiles').select().eq('user_role', 'driver');
      if (_searchQuery.isNotEmpty) {
        driverQuery = driverQuery.or('full_name.ilike.%$_searchQuery%,phone.ilike.%$_searchQuery%');
      }
      final drivers = await driverQuery.limit(20);

      // 2. Fetch recent penalties
      final penalties = await _supabase
          .from('penalties')
          .select('*, profiles!penalties_user_id_fkey(full_name)')
          .order('created_at', ascending: false)
          .limit(10);

      setState(() {
        _drivers = List<Map<String, dynamic>>.from(drivers);
        _recentPenalties = List<Map<String, dynamic>>.from(penalties);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching admin data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _issuePenalty(Map<String, dynamic> driver) async {
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.red),
            const SizedBox(width: 8),
            Text('مخالفة لـ ${driver['full_name'] ?? 'السائق'}'),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'مبلغ الخصم (SDG)',
                  prefixIcon: Icon(Icons.money_off, color: Colors.red),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'يرجى إدخال المبلغ';
                  if (double.tryParse(val) == null) return 'أرقام فقط';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'سبب المخالفة',
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 2,
                validator: (val) => (val == null || val.isEmpty) ? 'يرجى ذكر السبب' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('خصم المبلغ'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final penaltyAmount = double.parse(amountController.text);
        final driverId = driver['id'];

        // 1. Get current balance
        final profile = await _supabase.from('profiles').select('balance').eq('id', driverId).single();
        final currentBalance = (profile['balance'] as num?)?.toDouble() ?? 0.0;

        // Optional: Check if balance enough (uncomment if you want to prevent negative)
        /*
        if (currentBalance < penaltyAmount) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرصيد لا يكفي للخصم')));
           return;
        }
        */

        // 2. Insert penalty record
        await _supabase.from('penalties').insert({
          'user_id': driverId,
          'amount': penaltyAmount,
          'reason': reasonController.text,
        });

        // 3. Update balance (Subtraction)
        await _supabase.from('profiles').update({
          'balance': currentBalance - penaltyAmount
        }).eq('id', driverId);

        _fetchData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم خصم $penaltyAmount SDG من ${driver['full_name']}'),
              backgroundColor: Colors.red,
            ),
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
      appBar: AppBar(title: const Text('إدارة المخالفات')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('البحث عن سائق', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (val) {
                      setState(() => _searchQuery = val);
                      _fetchData();
                    },
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم أو رقم الهاتف...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_drivers.isNotEmpty) ...[
                    const Text('نتائج البحث', style: TextStyle(color: AppTheme.textLight, fontSize: 14)),
                    const SizedBox(height: 8),
                    ..._drivers.map((d) => _buildDriverCard(d)),
                  ] else if (_searchQuery.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: Text('لا يوجد سائق بهذا الاسم')),
                    ),
                  const SizedBox(height: 32),
                  const Row(
                    children: [
                      Icon(Icons.history, color: AppTheme.primaryColor),
                      SizedBox(width: 8),
                      Text('أحدث المخالفات الصادرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildRecentPenalties(),
                ],
              ),
            ),
    );
  }

  Widget _buildDriverCard(Map<String, dynamic> d) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(d['full_name'] ?? 'سائق غير معروف', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('الرصيد الحالي: ${d['balance'] ?? 0} SDG'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.account_balance_wallet_outlined, color: AppTheme.primaryColor),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DriverFinanceScreen(
                      driverId: d['id'],
                      driverName: d['full_name'] ?? 'سائق',
                    ),
                  ),
                );
              },
              tooltip: 'السجل المالي',
            ),
            const SizedBox(width: 4),
            ElevatedButton.icon(
              onPressed: () => _issuePenalty(d),
              icon: const Icon(Icons.remove_circle_outline, size: 18),
              label: const Text('مخالفة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[50],
                foregroundColor: Colors.red,
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentPenalties() {
    if (_recentPenalties.isEmpty) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(20.0),
        child: Text('لا توجد مخالفات مسجلة حالياً'),
      ));
    }

    return Column(
      children: _recentPenalties.map((p) {
        final driverName = p['profiles']?['full_name'] ?? 'سائق';
        final date = DateTime.tryParse(p['created_at'] ?? '') ?? DateTime.now();
        
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: Colors.red.withOpacity(0.02),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.red.withOpacity(0.1)),
          ),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.red,
              child: Icon(Icons.gavel, color: Colors.white, size: 20),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(driverName, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('-${p['amount']} SDG', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p['reason'] ?? 'بدون سبب', maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(DateFormat('yyyy/MM/dd HH:mm').format(date), style: const TextStyle(fontSize: 11, color: AppTheme.textLight)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
