import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../database_helper.dart';
import '../models/barang_model.dart';

class AddEditBarangPage extends StatefulWidget {
  final BarangModel? barang;
  const AddEditBarangPage({super.key, this.barang});

  @override
  State<AddEditBarangPage> createState() => _AddEditBarangPageState();
}

class _AddEditBarangPageState extends State<AddEditBarangPage> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _barcodeController;
  late TextEditingController _namaController;
  late TextEditingController _hargaBeliController;
  late TextEditingController _hargaJualController;
  late TextEditingController _stokController;
  late TextEditingController _kategoriController;
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    _barcodeController = TextEditingController(text: widget.barang?.kodeBarcode);
    _namaController = TextEditingController(text: widget.barang?.namaBarang);
    _hargaBeliController = TextEditingController(text: widget.barang?.hargaBeli?.toString());
    _hargaJualController = TextEditingController(text: widget.barang?.hargaJual?.toString());
    _stokController = TextEditingController(text: widget.barang?.stok?.toString());
    _kategoriController = TextEditingController(text: widget.barang?.kategori);
    _imagePath = widget.barang?.foto;
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _namaController.dispose();
    _hargaBeliController.dispose();
    _hargaJualController.dispose();
    _stokController.dispose();
    _kategoriController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() => _imagePath = pickedFile.path);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil gambar: $e')),
      );
    }
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _saveData() async {
    if (_formKey.currentState!.validate()) {
      final barang = BarangModel(
        idBarang: widget.barang?.idBarang,
        kodeBarcode: _barcodeController.text,
        namaBarang: _namaController.text,
        hargaBeli: int.parse(_hargaBeliController.text),
        hargaJual: int.parse(_hargaJualController.text),
        stok: int.parse(_stokController.text),
        kategori: _kategoriController.text,
        foto: _imagePath,
      );

      if (widget.barang == null) {
        await _dbHelper.insertBarang(barang.toMap());
      } else {
        await _dbHelper.updateBarang(barang.toMap());
      }

      if (mounted) Navigator.pop(context, true);
    }
  }

  void _deleteData() async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Barang?'),
        content: const Text('Data ini akan dihapus secara permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.deleteBarang(widget.barang!.idBarang!);
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.barang == null ? 'TAMBAH BARANG' : 'EDIT BARANG'),
        actions: [
          if (widget.barang != null)
            IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: _deleteData),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildImagePicker(),
              const SizedBox(height: 30),
              _buildTextField(_barcodeController, 'Kode Barcode', Icons.qr_code_scanner, isRequired: true),
              _buildTextField(_namaController, 'Nama Barang', Icons.shopping_bag_outlined, isRequired: true),
              _buildTextField(_kategoriController, 'Kategori', Icons.category_outlined),
              Row(
                children: [
                  Expanded(child: _buildTextField(_hargaBeliController, 'Harga Beli', Icons.download, isNumber: true)),
                  const SizedBox(width: 15),
                  Expanded(child: _buildTextField(_hargaJualController, 'Harga Jual', Icons.upload, isNumber: true)),
                ],
              ),
              _buildTextField(_stokController, 'Stok Awal', Icons.inventory_2_outlined, isNumber: true),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _saveData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: Text(
                    widget.barang == null ? 'SIMPAN BARANG' : 'UPDATE BARANG',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _showPickerOptions,
      child: Center(
        child: Stack(
          children: [
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5)),
                ],
              ),
              child: _imagePath != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.file(File(_imagePath!), fit: BoxFit.cover),
                    )
                  : const Icon(Icons.add_a_photo_outlined, size: 50, color: Colors.grey),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Colors.indigo, shape: BoxShape.circle),
                child: const Icon(Icons.edit, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isNumber = false, bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) return '$label wajib diisi';
          if (isNumber && value != null && value.isNotEmpty && int.tryParse(value) == null) return 'Masukkan angka yang valid';
          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }
}
