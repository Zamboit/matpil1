import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database_helper.dart';
import '../models/barang_model.dart';

class KasirPage extends StatefulWidget {
  const KasirPage({super.key});

  @override
  State<KasirPage> createState() => _KasirPageState();
}

class _KasirPageState extends State<KasirPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

  List<BarangModel> _allItems = [];
  List<BarangModel> _filteredItems = [];
  Map<int, int> _cart = {}; // Map of id_barang -> quantity
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final data = await _dbHelper.queryAllBarang();
    setState(() {
      _allItems = data.map((item) => BarangModel.fromMap(item)).toList();
      _filteredItems = _allItems;
      _isLoading = false;
    });
  }

  void _filterItems(String query) {
    setState(() {
      _filteredItems = _allItems
          .where((item) =>
              (item.namaBarang?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
              (item.kodeBarcode?.contains(query) ?? false))
          .toList();
    });
  }

  void _addToCart(BarangModel barang) {
    setState(() {
      if (_cart.containsKey(barang.idBarang)) {
        _cart[barang.idBarang!] = _cart[barang.idBarang!]! + 1;
      } else {
        _cart[barang.idBarang!] = 1;
      }
    });
  }

  int get _totalItems => _cart.values.fold(0, (sum, qty) => sum + qty);
  int get _totalPrice {
    return _cart.entries.fold(0, (sum, entry) {
      final item = _allItems.firstWhere((element) => element.idBarang == entry.key);
      return sum + (item.hargaJual! * entry.value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('KASIR', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildProductGrid(),
          ),
          if (_cart.isNotEmpty) _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        onChanged: _filterItems,
        decoration: InputDecoration(
          hintText: 'Cari nama atau kode barang...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildProductGrid() {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      itemCount: _filteredItems.length,
      itemBuilder: (context, index) {
        final item = _filteredItems[index];
        final qtyInCart = _cart[item.idBarang] ?? 0;

        return InkWell(
          onTap: () => _addToCart(item),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: qtyInCart > 0 ? Border.all(color: Colors.indigo, width: 2) : null,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5),
              ],
            ),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                        child: item.foto != null && item.foto!.isNotEmpty
                            ? Image.file(File(item.foto!), width: double.infinity, fit: BoxFit.cover)
                            : Container(color: Colors.grey[200], child: const Icon(Icons.image, color: Colors.grey)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.namaBarang ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(currencyFormat.format(item.hargaJual), style: const TextStyle(color: Colors.indigo, fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (qtyInCart > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: CircleAvatar(
                      backgroundColor: Colors.indigo,
                      radius: 12,
                      child: Text('$qtyInCart', style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _showCartDetails,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Total ($_totalItems Item)', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    Text(currencyFormat.format(_totalPrice), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            ElevatedButton(
              onPressed: _showPaymentModal,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('BAYAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showCartDetails() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Detail Keranjang', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                    ],
                  ),
                ),
                const Divider(height: 0),
                Expanded(
                  child: ListView.builder(
                    itemCount: _cart.length,
                    itemBuilder: (context, index) {
                      final id = _cart.keys.elementAt(index);
                      final qty = _cart[id]!;
                      final item = _allItems.firstWhere((e) => e.idBarang == id);

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: item.foto != null ? FileImage(File(item.foto!)) : null,
                          child: item.foto == null ? const Icon(Icons.image) : null,
                        ),
                        title: Text(item.namaBarang ?? ''),
                        subtitle: Text('${currencyFormat.format(item.hargaJual)} x $qty'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                              onPressed: () {
                                setModalState(() {
                                  setState(() {
                                    if (qty > 1) {
                                      _cart[id] = qty - 1;
                                    } else {
                                      _cart.remove(id);
                                    }
                                  });
                                });
                              },
                            ),
                            Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                              onPressed: () {
                                setModalState(() {
                                  setState(() => _cart[id] = qty + 1);
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPaymentModal() {
    final TextEditingController bayarController = TextEditingController(text: _totalPrice.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Pembayaran', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Harga', style: TextStyle(color: Colors.grey)),
                  Text(currencyFormat.format(_totalPrice), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: bayarController,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Nominal Bayar',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (val) {
                  // The UI will update via the listener on bayarController
                },
              ),
              const SizedBox(height: 10),
              StatefulBuilder(
                builder: (context, setModalState) {
                  bayarController.addListener(() {
                    setModalState(() {});
                  });
                  int kembalian = (int.tryParse(bayarController.text) ?? 0) - _totalPrice;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Kembalian', style: TextStyle(color: Colors.grey)),
                      Text(currencyFormat.format(kembalian), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kembalian < 0 ? Colors.red : Colors.green)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _finalizeTransaction(int.tryParse(bayarController.text) ?? 0),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('PROSES TRANSAKSI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _finalizeTransaction(int bayar) async {
    if (bayar < _totalPrice) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Uang bayar tidak mencukupi!'), backgroundColor: Colors.red));
      return;
    }

    try {
      final String nomorTransaksi = 'TRX-${DateTime.now().millisecondsSinceEpoch}';
      final transaksi = {
        'nomor_transaksi': nomorTransaksi,
        'id_toko': 1, // Default/Placeholder
        'id_kasir': 1, // Default/Placeholder
        'tgl_transaksi': DateTime.now().toIso8601String(),
        'total_harga': _totalPrice,
        'bayar': bayar,
        'kembalian': bayar - _totalPrice,
        'status': 'SUKSES',
      };

      final List<Map<String, dynamic>> details = _cart.entries.map((e) {
        final item = _allItems.firstWhere((element) => element.idBarang == e.key);
        return {
          'id_barang': e.key,
          'jumlah': e.value,
          'harga_at_time': item.hargaJual,
          'subtotal': item.hargaJual! * e.value,
        };
      }).toList();

      await _dbHelper.insertTransaksi(transaksi, details);

      if (mounted) {
        Navigator.pop(context); // Close Payment Modal
        setState(() => _cart = {}); // Clear Cart
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi Berhasil!'), backgroundColor: Colors.green));
        _loadItems(); // Refresh items/stock
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Transaksi Gagal: $e'), backgroundColor: Colors.red));
    }
  }
}
