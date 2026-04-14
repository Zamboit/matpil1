import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database_helper.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
  
  String _dateFilterMode = 'HARI INI'; // 'HARI INI', 'BULAN INI', 'CUSTOM'
  DateTimeRange? _customDateRange;
  
  Map<String, dynamic> _reportData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    
    String? startStr;
    String? endStr;

    if (_dateFilterMode == 'HARI INI') {
      final now = DateTime.now();
      startStr = DateTime(now.year, now.month, now.day).toIso8601String();
      endStr = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();
    } else if (_dateFilterMode == 'BULAN INI') {
      final now = DateTime.now();
      startStr = DateTime(now.year, now.month, 1).toIso8601String();
      endStr = DateTime(now.year, now.month + 1, 0, 23, 59, 59).toIso8601String();
    } else if (_dateFilterMode == 'CUSTOM' && _customDateRange != null) {
      startStr = _customDateRange!.start.toIso8601String();
      endStr = _customDateRange!.end.add(const Duration(hours: 23, minutes: 59, seconds: 59)).toIso8601String();
    }

    final data = await _dbHelper.getReportData(startDate: startStr, endDate: endStr);
    setState(() {
      _reportData = data;
      _isLoading = false;
    });
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _customDateRange,
    );
    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _dateFilterMode = 'CUSTOM';
      });
      _loadReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('LAPORAN PENJUALAN', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSummaryGrid(),
                        const SizedBox(height: 30),
                        _buildCategorySection(),
                        const SizedBox(height: 30),
                        _buildBestSellersSection(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _filterButton('HARI INI'),
          _filterButton('BULAN INI'),
          _filterButton('CUSTOM'),
        ],
      ),
    );
  }

  Widget _filterButton(String mode) {
    bool isSelected = _dateFilterMode == mode;
    return InkWell(
      onTap: () {
        if (mode == 'CUSTOM') {
          _selectDateRange();
        } else {
          setState(() => _dateFilterMode = mode);
          _loadReport();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.indigo : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          mode,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[600],
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 15,
      mainAxisSpacing: 15,
      childAspectRatio: 1.5,
      children: [
        _buildStatItem('Omzet', _reportData['omzet'] ?? 0, Icons.payments, Colors.blue),
        _buildStatItem('Modal', _reportData['modal'] ?? 0, Icons.shopping_basket, Colors.orange),
        _buildStatItem('Profit', _reportData['laba'] ?? 0, Icons.trending_up, Colors.green),
        _buildStatItem('Transaksi', _reportData['trx_count'] ?? 0, Icons.receipt_long, Colors.purple, isCurrency: false),
      ],
    );
  }

  Widget _buildStatItem(String title, dynamic value, IconData icon, Color color, {bool isCurrency = true}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              isCurrency ? currencyFormat.format(value) : '$value Trx',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection() {
    final List kategori = _reportData['kategori'] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PENJUALAN PER KATEGORI',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, letterSpacing: 1.1),
        ),
        const SizedBox(height: 15),
        kategori.isEmpty
            ? _emptyDataBuilder()
            : Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: kategori.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = kategori[index];
                    return ListTile(
                      title: Text(item['kategori'] ?? 'Lainnya', style: const TextStyle(fontSize: 14)),
                      trailing: Text(
                        currencyFormat.format(item['total']),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                      ),
                    );
                  },
                ),
              ),
      ],
    );
  }

  Widget _buildBestSellersSection() {
    final List terlaris = _reportData['terlaris'] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BARANG PALING LARIS',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, letterSpacing: 1.1),
        ),
        const SizedBox(height: 15),
        terlaris.isEmpty
            ? _emptyDataBuilder()
            : Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: terlaris.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = terlaris[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.indigo.withOpacity(0.1),
                        child: Text('${index + 1}', style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
                      ),
                      title: Text(item['nama_barang'], style: const TextStyle(fontSize: 14)),
                      trailing: Text(
                        '${item['total_qty']} Terjual',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                    );
                  },
                ),
              ),
      ],
    );
  }

  Widget _emptyDataBuilder() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(20.0),
        child: Text('Tidak ada data penjualan pada periode ini', style: TextStyle(color: Colors.grey, fontSize: 13)),
      ),
    );
  }
}
