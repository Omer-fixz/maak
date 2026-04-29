import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DriverManagementScreen extends StatefulWidget {
  const DriverManagementScreen({super.key});

  @override
  State<DriverManagementScreen> createState() => _DriverManagementScreenState();
}

class _DriverManagementScreenState extends State<DriverManagementScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _topupRequests = [];
  List<Map<String, dynamic>> _drivers = [];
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
      // 1. Fetch pending topup requests
      final topups = await _supabase
          .from('topup_requests')
          .select('*, profiles(full_name, phone)')
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      // 2. Fetch all drivers for manual adjustment
      var driverQuery = _supabase.from('profiles').select().eq('role', 'driver');
      if (_searchQuery.isNotEmpty) {
        driverQuery = driverQuery.or('full_name.ilike.%$_searchQuery%,phone.ilike.%$_searchQuery%');
      }
      final drivers = await driverQuery.limit(20);

      setState(() {
        _topupRequests = List<Map<String, dynamic>>.from(topups);
        _drivers = List<Map<String, dynamic>>.from(drivers);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching admin data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _approveTopup(Map<String, dynamic> request) async {
    try {
      final requestId = request['id'];
      final driverId = request['driver_id'];
      final amount = (request['amount'] as num).toDouble();

      // Start transaction-like flow (Supabase doesn't have direct multi-table transactions in client, but we can use RPC or sequence)
      // 1. Update request status
      await _supabase.from('topup_requests').update({'status': 'approved'}).eq('id', requestId);

      // 2. Increment driver balance
      final profile = await _supabase.from('profiles').select('balance').eq('id', driverId).single();
      final currentBalance = (profile['balance'] as num?)?.toDouble() ?? 0.0;
      
      await _supabase.from('profiles').update({
        'balance': currentBalance + amount
      }).eq('id', driverId);

      _fetchData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الموافقة وتحديث الرصيد')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
  }

  Future<void> _manualAdjust(Map<String, dynamic> driver) async {
    final controller = TextEditingController(text: driver['balance']?.toString() ?? '0');
    final amount = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تعديل رصيد ${driver['full_name']}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'الرصيد الجديد'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, double.tryParse(controller.text)),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    if (amount != null) {
      try {
        await _supabase.from('profiles').update({'balance': amount}).eq('id', driver['id']);
        _fetchData();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  Future<void> _issuePenalty(Map<String, dynamic> driver) async {
    final amountController = TextEditingController();
    final reasonController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إصدار مخالفة', style: TextStyle(color: Colors.red)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'مبلغ المخالفة'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(labelText: 'السبب'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, {
              'amount': amountController.text,
              'reason': reasonController.text,
            }),
            child: const Text('إصدار'),
          ),
        ],
      ),
    );

    if (result != null && result['amount']!.isNotEmpty) {
      try {
        final penaltyAmount = double.parse(result['amount']!);
        
        // 1. Create penalty record
        await _supabase.from('penalties').insert({
          'driver_id': driver['id'],
          'amount': penaltyAmount,
          'reason': result['reason'],
          'created_at': DateTime.now().toIso8601String(),
        });

        // 2. Deduct from balance
        final profile = await _supabase.from('profiles').select('balance').eq('id', driver['id']).single();
        final currentBalance = (profile['balance'] as num?)?.toDouble() ?? 0.0;
        
        await _supabase.from('profiles').update({
          'balance': currentBalance - penaltyAmount
        }).eq('id', driver['id']);

        _fetchData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إصدار المخالفة وخصمها من الرصيد')));
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة السائقين والأرصدة'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'طلبات الشحن'),
              Tab(text: 'قائمة السائقين'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildTopupRequests(),
                  _buildDriversList(),
                ],
              ),
      ),
    );
  }

  Widget _buildTopupRequests() {
    if (_topupRequests.isEmpty) {
      return const Center(child: Text('لا توجد طلبات معلقة'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _topupRequests.length,
      itemBuilder: (context, i) {
        final req = _topupRequests[i];
        final profile = req['profiles'];
        return Card(
          child: ListTile(
            title: Text(profile['full_name'] ?? 'سائق'),
            subtitle: Text('المبلغ: ${req['amount']} ج\nالهاتف: ${profile['phone']}'),
            trailing: ElevatedButton(
              onPressed: () => _approveTopup(req),
              child: const Text('موافقة'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDriversList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            onChanged: (val) {
              setState(() => _searchQuery = val);
              _fetchData();
            },
            decoration: const InputDecoration(
              hintText: 'بحث بالاسم أو الهاتف...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _drivers.length,
            itemBuilder: (context, i) {
              final d = _drivers[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  title: Text(d['full_name'] ?? 'بدون اسم'),
                  subtitle: Text('الرصيد: ${d['balance'] ?? 0} ج'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _manualAdjust(d),
                      ),
                      IconButton(
                        icon: const Icon(Icons.warning_amber_rounded, color: Colors.red),
                        onPressed: () => _issuePenalty(d),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
