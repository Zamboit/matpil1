import 'dart:io';
import 'package:flutter/material.dart';
import '../database_helper.dart';
import '../models/barang_model.dart';
import '../widgets/image_viewer.dart';
import 'add_edit_barang_page.dart';
import 'package:intl/intl.dart';

class BarangPage extends StatefulWidget {
  const BarangPage({super.key});

  @override
  State<BarangPage> createState() => _BarangPageState();
}

class _BarangPageState extends State<BarangPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<BarangModel> _barangList = [];
  bool _isLoading = true;
  int _totalJenis = 0;
  int _totalStok = 0;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData([String? query]) async {
    setState(() => _isLoading = true);
    
    final data = query != null && query.isNotEmpty 
        ? await _dbHelper.searchBarang(query)
        : await _dbHelper.queryAllBarang();
        
    final stats = await _dbHelper.getBarangStats();

    setState(() {
      _barangList = data.map((item) => BarangModel.fromMap(item)).toList();
      _totalJenis = stats['total_jenis'];
      _totalStok = stats['total_stok'];
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('DATA BARANG', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          _buildStatsCard(),
          _buildSearchBar(),
          Expanded(
            child: _isLoading 
                ? const Center(child: CircularProgressIndicator())
                : _barangList.isEmpty
                    ? const Center(child: Text('Tidak ada data barang'))
                    : _buildBarangGrid(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditBarangPage()),
          );
          if (result == true) _refreshData();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.indigo,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Total Jenis', _totalJenis.toString(), Icons.category_outlined),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildStatItem('Total Stok', _totalStok.toString(), Icons.inventory_2_outlined),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => _refreshData(value),
        decoration: InputDecoration(
          hintText: 'Cari nama atau barcode...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }

  Widget _buildBarangGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        childAspectRatio: 0.75,
      ),
      itemCount: _barangList.length,
      itemBuilder: (context, index) {
        final barang = _barangList[index];
        return _buildBarangCard(barang);
      },
    );
  }

  Widget _buildBarangCard(BarangModel barang) {
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return InkWell(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AddEditBarangPage(barang: barang)),
        );
        if (result == true) _refreshData();
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Section
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (barang.foto != null && barang.foto!.isNotEmpty) {
                    showImageViewer(context, barang.foto!, barang.namaBarang ?? 'Foto Barang');
                  }
                },
                child: Hero(
                  tag: barang.foto ?? barang.idBarang.toString(),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                    ),
                    child: (barang.foto != null && barang.foto!.isNotEmpty)
                        ? ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                            child: Image.file(File(barang.foto!), fit: BoxFit.cover),
                          )
                        : const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                  ),
                ),
              ),
            ),
            // Info Section
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    barang.namaBarang ?? '-',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currencyFormat.format(barang.hargaJual ?? 0),
                    style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Stok: ${barang.stok ?? 0}',
                        style: TextStyle(
                          color: (barang.stok ?? 0) < 5 ? Colors.red : Colors.black54,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Icon(Icons.edit_note, size: 18, color: Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
