import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';

const kPaymentApps = [
  {'id': 'cash',    'label': 'كاش',          'icon': Icons.money},
  {'id': 'my_cash', 'label': 'ماي كاش',      'icon': Icons.account_balance_wallet},
  {'id': 'bankak',  'label': 'بنكك',          'icon': Icons.account_balance},
  {'id': 'fawry',   'label': 'فوري',          'icon': Icons.payment},
  {'id': 'vodafone','label': 'فودافون كاش',   'icon': Icons.phone_android},
  {'id': 'zain',    'label': 'زين كاش',       'icon': Icons.mobile_friendly},
];

class PaymentMethodsScreen extends StatefulWidget {
  final bool isDriver;
  const PaymentMethodsScreen({super.key, this.isDriver = false});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  List<String> _selectedPayments = ['cash'];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) return;

      // Try to fetch from profiles table (user_type dependent)
      final data = await Supabase.instance.client
          .from('profiles')
          .select('available_payment_apps')
          .eq('id', uid)
          .single();

      final list = data['available_payment_apps'] as List<dynamic>?;
      if (list != null) {
        setState(() {
          _selectedPayments = list.map((e) => e.toString()).toList();
          // Ensure 'cash' is always there if list was empty or something
          if (_selectedPayments.isEmpty) _selectedPayments.add('cash');
        });
      }
    } catch (e) {
      debugPrint('Error loading payments: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _togglePayment(String id) async {
    setState(() {
      if (_selectedPayments.contains(id)) {
        if (_selectedPayments.length > 1) _selectedPayments.remove(id);
      } else {
        _selectedPayments.add(id);
      }
    });
    
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid != null) {
      await Supabase.instance.client
          .from('profiles')
          .update({'available_payment_apps': _selectedPayments})
          .eq('id', uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طرق الدفع')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  widget.isDriver 
                      ? 'اختر وسائل الدفع التي تقبلها من العملاء' 
                      : 'وسائل الدفع المفضلة لديك',
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 14),
                ),
                const SizedBox(height: 20),
                ...kPaymentApps.map((app) {
                  final id       = app['id'] as String;
                  final label    = app['label'] as String;
                  final icon     = app['icon'] as IconData;
                  final isActive = _selectedPayments.contains(id);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isActive
                              ? AppTheme.primaryColor
                              : Colors.grey.shade200,
                          width: isActive ? 2 : 1,
                        )),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppTheme.primaryColor.withValues(alpha: 0.1)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(icon,
                            color: isActive
                                ? AppTheme.primaryColor
                                : AppTheme.textLight),
                      ),
                      title: Text(label,
                          style: TextStyle(
                              fontWeight: isActive
                                  ? FontWeight.bold
                                  : FontWeight.normal)),
                      trailing: Switch.adaptive(
                        value: isActive,
                        onChanged: (_) => _togglePayment(id),
                        activeColor: AppTheme.primaryColor,
                      ),
                      onTap: () => _togglePayment(id),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
