import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:maak/features/delivery/data/repositories/delivery_providers.dart';
import 'package:maak/models/transaction_model.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:maak/services/image_service.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  final _imageService = ImageService();

  String get _userId => Supabase.instance.client.auth.currentUser?.id ?? '';

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsStreamProvider(_userId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('المحفظة'),
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildBalanceCard(),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(Icons.history, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text('سجل المعاملات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: transactionsAsync.when(
              data: (transactions) {
                if (transactions.isEmpty) {
                  return const Center(child: Text('لا توجد معاملات بعد'));
                }
                return ListView.builder(
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final tx = transactions[index] as TransactionModel;
                    return _TransactionTile(transaction: tx);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showTopupDialog,
        label: const Text('شحن رصيد'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBalanceCard() {
    // Ideally balance should also be streamed from a ProfileRepository
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, Color(0xFF1B5E20)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: const Column(
        children: [
          Text('الرصيد الحالي', style: TextStyle(color: Colors.white70, fontSize: 16)),
          SizedBox(height: 8),
          Text('0.00 SDG', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _showTopupDialog() {
    final amountController = TextEditingController();
    File? image;
    bool isUploadingLocal = false;

    showModalBottomSheet(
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
                  labelText: 'المبلغ (SDG)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final picked = await _imageService.pickImage(source: ImageSource.gallery);
                  if (picked != null) setModalState(() => image = picked);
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
                    : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt), Text('ارفاق صورة الإيصال')]),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isUploadingLocal ? null : () async {
                    if (amountController.text.isEmpty) return;
                    if (image == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('الرجاء إرفاق صورة الإيصال أولاً')),
                      );
                      return;
                    }

                    setModalState(() => isUploadingLocal = true);

                    try {
                      final imageUrl = await _imageService.uploadImage(image!, 'topup_receipts');
                      if (imageUrl == null) {
                        throw Exception('فشل رفع صورة الإيصال');
                      }

                      // Save in topup_requests table in Supabase
                      await Supabase.instance.client.from('topup_requests').insert({
                        'user_id': _userId,
                        'amount': double.parse(amountController.text.trim()),
                        'status': 'pending',
                        'proof_url': imageUrl,
                      });

                      // Logic to save transaction via repository
                      final tx = TransactionModel.createNew(
                        userId: _userId,
                        amount: double.parse(amountController.text.trim()),
                        type: 'topup',
                        description: 'طلب شحن رصيد',
                      );
                      await ref.read(transactionRepositoryProvider).saveTransaction(tx);

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم إرسال طلب الشحن بنجاح')),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('حدث خطأ: $e')),
                        );
                      }
                    } finally {
                      setModalState(() => isUploadingLocal = false);
                    }
                  },
                  child: isUploadingLocal
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('تأكيد الطلب'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  const _TransactionTile({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == 'topup';
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isCredit ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
        child: Icon(isCredit ? Icons.add : Icons.remove, color: isCredit ? Colors.green : Colors.red),
      ),
      title: Text(transaction.description ?? transaction.type),
      subtitle: Text(transaction.createdAt?.toString() ?? ''),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${isCredit ? "+" : "-"}${transaction.amount} SDG',
            style: TextStyle(fontWeight: FontWeight.bold, color: isCredit ? Colors.green : Colors.red),
          ),
          Icon(
            transaction.isSynced ? Icons.check_circle : Icons.cloud_upload,
            size: 14,
            color: transaction.isSynced ? Colors.green : Colors.orange,
          ),
        ],
      ),
    );
  }
}
