import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database_helper.dart';

class DetailTransaksiPage extends StatefulWidget {
  final Map<String, dynamic> transaction;
  const DetailTransaksiPage({super.key, required this.transaction});

  @override
  State<DetailTransaksiPage> createState() => _DetailTransaksiPageState();
}

class _DetailTransaksiPageState extends State<DetailTransaksiPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
  final dateFormat = DateFormat('dd MMMM yyyy, HH:mm');

  List<Map<String, dynamic>> _details = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final data = await _dbHelper.queryDetailItems(widget.transaction['id_transaksi']);
    setState(() {
      _details = data;
      _isLoading = false;
    });
  }

  void _handleCancel() async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Transaksi?'),
        content: const Text('Status akan diubah menjadi BATAL dan stok barang akan dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Tutup')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.cancelTransaksi(widget.transaction['id_transaksi']);
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isBatal = widget.transaction['status'] == 'BATAL';

    return Scaffold(
      appBar: AppBar(
        title: const Text('DETAIL TRANSAKSI'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(isBatal),
                        const SizedBox(height: 30),
                        const Text('Item Pembelian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const Divider(),
                        _buildItemList(),
                        const Divider(),
                        _buildSummary(),
                      ],
                    ),
                  ),
                ),
                if (!isBatal) _buildFooterButton(),
              ],
            ),
    );
  }

  Widget _buildHeader(bool isBatal) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('ID Trx: ${widget.transaction['nomor_transaksi']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              if (isBatal)
                const Text('DIBATALKAN', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 10)),
            ],
          ),
          const Divider(height: 30),
          _buildInfoRow('Tanggal', dateFormat.format(DateTime.parse(widget.transaction['tgl_transaksi']))),
          _buildInfoRow('Kasir', widget.transaction['nama_kasir'] ?? 'Admin'),
          _buildInfoRow('Status', widget.transaction['status'] ?? 'SUKSES'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildItemList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _details.length,
      itemBuilder: (context, index) {
        final item = _details[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(item['nama_barang'] ?? '-'),
          subtitle: Text('${currencyFormat.format(item['harga_at_time'])} x ${item['jumlah']}'),
          trailing: Text(currencyFormat.format(item['subtotal'])),
        );
      },
    );
  }

  Widget _buildSummary() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          _buildSummaryRow('Total Harga', currencyFormat.format(widget.transaction['total_harga']), isBold: true),
          _buildSummaryRow('Bayar', currencyFormat.format(widget.transaction['bayar'])),
          _buildSummaryRow('Kembalian', currencyFormat.format(widget.transaction['kembalian'])),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  Widget _buildFooterButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: OutlinedButton.icon(
          onPressed: _handleCancel,
          icon: const Icon(Icons.cancel_outlined, color: Colors.red),
          label: const Text('BATALKAN TRANSAKSI', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      ),
    );
  }
}
