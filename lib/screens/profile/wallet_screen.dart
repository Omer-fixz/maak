import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _supabase = Supabase.instance.client;
  bool _isUploading = false;

  String get _userId => _supabase.auth.currentUser!.id;

  // Stream for Realtime Balance
  late final Stream<List<Map<String, dynamic>>> _balanceStream;
  // Stream for Realtime Top-up Requests
  late final Stream<List<Map<String, dynamic>>> _topupStream;

  @override
  void initState() {
    super.initState();
    _balanceStream = _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', _userId);

    _topupStream = _supabase
        .from('topup_requests')
        .stream(primaryKey: ['id'])
        .eq('user_id', _userId) // Updated to user_id as per request
        .order('created_at');
  }

  Future<void> _handleTopup() async {
    final amountController = TextEditingController();
    File? image;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('طلب شحن رصيد جديد', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'المبلغ المراد شحنه (SDG)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.money),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
                  if (picked != null) setModalState(() => image = File(picked.path));
                },
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: image != null 
                    ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(image!, fit: BoxFit.cover))
                    : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, color: Colors.grey), Text('ارفاق صورة الإيصال')]),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isUploading) ? null : () async {
                    if (amountController.text.isEmpty || image == null) return;
                    Navigator.pop(context);
                    await _uploadReceiptAndSubmit(amountController.text, image!);
                  },
                  child: const Text('تأكيد الطلب'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadReceiptAndSubmit(String amount, File file) async {
    setState(() => _isUploading = true);
    try {
      final fileName = '$_userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      // 1. Upload to Storage
      await _supabase.storage.from('receipts').upload(fileName, file);
      final publicUrl = _supabase.storage.from('receipts').getPublicUrl(fileName);

      // 2. Insert Record
      await _supabase.from('topup_requests').insert({
        'user_id': _userId,
        'amount': double.parse(amount),
        'proof_url': publicUrl,
        'status': 'pending',
      });

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم رفع الطلب بنجاح ✅')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في العملية: $e')));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('محفظتي الرقمية')),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildRealtimeBalanceCard()),
              SliverToBoxAdapter(child: _buildActionButtons()),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
                  child: Text('سجل العمليات المباشر', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              _buildRealtimeTransactionList(),
            ],
          ),
          if (_isUploading)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _buildRealtimeBalanceCard() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _balanceStream,
      builder: (context, snapshot) {
        final balance = snapshot.hasData && snapshot.data!.isNotEmpty 
            ? (snapshot.data!.first['balance'] as num).toDouble() 
            : 0.0;
        
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.primaryColor, Color(0xFF004D40)]),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('الرصيد المتوفر حالياً', style: TextStyle(color: Colors.white70, fontSize: 16)),
              const SizedBox(height: 8),
              Text('${balance.toStringAsFixed(2)} SDG', 
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_supabase.auth.currentUser?.email ?? '', style: const TextStyle(color: Colors.white54)),
                  const Icon(Icons.contactless_outlined, color: Colors.white54),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _actionButton(
              icon: Icons.account_balance_wallet,
              label: 'شحن رصيد',
              color: AppTheme.primaryColor,
              onTap: _handleTopup,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _actionButton(
              icon: Icons.payments_outlined,
              label: 'سحب',
              color: Colors.blueGrey,
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildRealtimeTransactionList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _topupStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())));
        }
        
        final transactions = snapshot.data ?? [];
        if (transactions.isEmpty) {
          return const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(40), child: Text('لا توجد عمليات شحن حالياً'))));
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final item = transactions[index];
              final status = item['status'] as String;
              final amount = item['amount'];
              
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5)],
                ),
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFE0F2F1), child: Icon(Icons.add, color: AppTheme.primaryColor)),
                  title: const Text('شحن رصيد (طلب مالي)', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(item['created_at'].toString().substring(0, 10)),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('+$amount ج', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                      _statusBadge(status),
                    ],
                  ),
                ),
              );
            },
            childCount: transactions.length,
          ),
        );
      },
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    String text;
    switch (status) {
      case 'approved': color = Colors.green; text = 'مقبول'; break;
      case 'rejected': color = Colors.red; text = 'مرفوض'; break;
      default: color = Colors.orange; text = 'قيد المراجعة';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
