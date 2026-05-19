import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:maak/theme/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class DriverFinanceScreen extends StatefulWidget {
  final String driverId;
  final String driverName;

  const DriverFinanceScreen({
    super.key,
    required this.driverId,
    required this.driverName,
  });

  @override
  State<DriverFinanceScreen> createState() => _DriverFinanceScreenState();
}

class _DriverFinanceScreenState extends State<DriverFinanceScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _allLedgerData = [];
  List<Map<String, dynamic>> _filteredLedger = [];
  bool _isLoading = true;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _fetchLedger();
  }

  Future<void> _fetchLedger() async {
    setState(() => _isLoading = true);
    try {
      final response = await _supabase
          .from('full_ledger')
          .select()
          .eq('user_id', widget.driverId)
          .order('created_at', ascending: false);

      final data = List<Map<String, dynamic>>.from(response);
      
      setState(() {
        _allLedgerData = data;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching ledger: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _applyFilters() {
    if (_selectedDateRange == null) {
      _filteredLedger = _allLedgerData;
    } else {
      _filteredLedger = _allLedgerData.where((item) {
        final date = DateTime.parse(item['created_at']);
        return date.isAfter(_selectedDateRange!.start) && 
               date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)));
      }).toList();
    }
  }

  Future<void> _generatePdf() async {
    final pdf = pw.Document();
    
    // Load a font that supports Arabic if possible, or use standard for now
    // Note: Standard PDF fonts don't support Arabic well, but for this demo we'll structure it.
    
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Financial Report: ${widget.driverName}', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                  pw.Text(DateFormat('yyyy/MM/dd').format(DateTime.now())),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                pw.Column(children: [
                   pw.Text('Total Top-ups'),
                   pw.Text('${_totalTopups.toStringAsFixed(2)} SDG', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ]),
                pw.Column(children: [
                   pw.Text('Total Penalties'),
                   pw.Text('${_totalPenalties.toStringAsFixed(2)} SDG', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ]),
              ],
            ),
            pw.Divider(),
            pw.Table.fromTextArray(
              headers: ['Date', 'Type', 'Amount', 'Note'],
              data: _filteredLedger.map((item) {
                return [
                  DateFormat('yyyy/MM/dd').format(DateTime.parse(item['created_at'])),
                  item['type'] == 'topup' ? 'Deposit' : 'Penalty',
                  '${item['amount']} SDG',
                  item['note'] ?? ''
                ];
              }).toList(),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _selectedDateRange,
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
        _applyFilters();
      });
    }
  }

  void _clearFilter() {
    setState(() {
      _selectedDateRange = null;
      _filteredLedger = _allLedgerData;
    });
  }

  double get _totalTopups {
    return _filteredLedger
        .where((item) => item['type'] == 'topup')
        .fold(0.0, (sum, item) => sum + (item['amount'] as num).toDouble());
  }

  double get _totalPenalties {
    return _filteredLedger
        .where((item) => item['type'] == 'penalty')
        .fold(0.0, (sum, item) => sum + (item['amount'] as num).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('السجل المالي: ${widget.driverName}'),
        actions: [
          IconButton(
            icon: Icon(_selectedDateRange == null ? Icons.calendar_month : Icons.filter_list_off),
            onPressed: _selectedDateRange == null ? _pickDateRange : _clearFilter,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _generatePdf,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchLedger,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (_selectedDateRange != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      color: Colors.orange[50],
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الفترة المختارة مفعّلة'),
                          TextButton(onPressed: _clearFilter, child: const Text('إلغاء')),
                        ],
                      ),
                    ),
                  _buildSummaryHeader(),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredLedger.length,
                      itemBuilder: (context, index) => _buildTransactionItem(_filteredLedger[index]),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSummaryHeader() {
    final balance = _totalTopups - _totalPenalties;
    return Container(
      padding: const EdgeInsets.all(20),
      color: AppTheme.primaryColor.withOpacity(0.05),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _summaryItem('إجمالي الشحن', _totalTopups, Colors.green),
              _summaryItem('إجمالي الخصم', _totalPenalties, Colors.red),
            ],
          ),
          const SizedBox(height: 10),
          Text('صافي الرصيد: ${balance.toStringAsFixed(2)} SDG', 
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textLight, fontSize: 13)),
        Text(amount.toStringAsFixed(2), style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> item) {
    final bool isTopup = item['type'] == 'topup';
    return Card(
      child: ListTile(
        leading: Icon(isTopup ? Icons.add_circle : Icons.remove_circle, color: isTopup ? Colors.green : Colors.red),
        title: Text(isTopup ? 'إيداع' : 'خصم'),
        subtitle: Text(item['note'] ?? ''),
        trailing: Text('${item['amount']} SDG', style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
