import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';

class ProfileDashboardScreen extends StatefulWidget {
  const ProfileDashboardScreen({super.key});

  @override
  State<ProfileDashboardScreen> createState() => _ProfileDashboardScreenState();
}

class _ProfileDashboardScreenState extends State<ProfileDashboardScreen> {
  bool _isDriverMode = false;
  bool _isLoading = false;
  List<String> _selectedApps = [];

  // Bypass Auth: Hardcoded UUID for testing
  final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561';

  final List<String> _paymentOptions = ['My Cash', 'Bankak', 'Fawry', 'Cash'];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', _testUserId)
          .single();

      setState(() {
        _isDriverMode = data['user_role'] == 'driver';
        _selectedApps = List<String>.from(data['available_payment_apps'] ?? []);
      });
    } catch (e) {
      debugPrint('Error loading profile: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updatePaymentApps(List<String> apps) async {
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'available_payment_apps': apps})
          .eq('id', _testUserId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث طرق الدفع')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في التحديث: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Profile Info
            Stack(
              alignment: Alignment.center,
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: AppTheme.accentColor,
                  child: Icon(Icons.person, size: 50, color: AppTheme.white),
                ),
                if (_isDriverMode)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.backgroundColor, width: 3),
                      ),
                      child: const Icon(
                        Icons.verified,
                        color: AppTheme.white,
                        size: 20,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'عمر محمد',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            if (_isDriverMode)
              const Text(
                'سائق معتمد',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            
            const SizedBox(height: 32),
            
            // Toggle Driver/Passenger Mode (Read only for now or update in DB)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                         await Supabase.instance.client.from('profiles').update({'user_role': 'client'}).eq('id', _testUserId);
                         setState(() => _isDriverMode = false);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !_isDriverMode ? AppTheme.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: !_isDriverMode
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : [],
                        ),
                        child: const Text(
                          'راكب',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                         await Supabase.instance.client.from('profiles').update({'user_role': 'driver'}).eq('id', _testUserId);
                         setState(() => _isDriverMode = true);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _isDriverMode ? AppTheme.primaryColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: _isDriverMode
                              ? [
                                  BoxShadow(
                                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : [],
                        ),
                        child: Text(
                          'سائق',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: _isDriverMode ? AppTheme.white : AppTheme.textDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            if (_isDriverMode) _buildDriverSettings() else _buildPassengerActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'تطبيقات الدفع المتاحة لديك:',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ..._paymentOptions.map((app) {
          final isSelected = _selectedApps.contains(app);
          return CheckboxListTile(
            title: Text(app),
            value: isSelected,
            activeColor: AppTheme.primaryColor,
            onChanged: (bool? value) {
              setState(() {
                if (value == true) {
                  _selectedApps.add(app);
                } else {
                  _selectedApps.remove(app);
                }
              });
              _updatePaymentApps(_selectedApps);
            },
          );
        }),
        const Divider(height: 40),
        _buildDriverStats(),
      ],
    );
  }

  Widget _buildDriverStats() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'إحصائيات اليوم',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildStatCard('الرحلات', '5', Icons.drive_eta),
            const SizedBox(width: 16),
            _buildStatCard('الأرباح', '12,000 ج', Icons.account_balance_wallet),
          ],
        ),
      ],
    );
  }

  Widget _buildPassengerActions() {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.history, color: AppTheme.primaryColor),
          title: const Text('سجل الرحلات'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.payment, color: AppTheme.primaryColor),
          title: const Text('طرق الدفع'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.settings, color: AppTheme.primaryColor),
          title: const Text('الإعدادات'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 32),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: AppTheme.textLight)),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
