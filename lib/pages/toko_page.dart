import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../database_helper.dart';
import '../models/toko_model.dart';

class TokoPage extends StatefulWidget {
  const TokoPage({super.key});

  @override
  State<TokoPage> createState() => _TokoPageState();
}

class _TokoPageState extends State<TokoPage> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _namaController;
  late TextEditingController _alamatController;
  late TextEditingController _teleponController;
  late TextEditingController _sloganController;
  late TextEditingController _tiktokController;
  late TextEditingController _instagramController;
  late TextEditingController _facebookController;
  late TextEditingController _webController;
  late TextEditingController _teleTokenController;
  late TextEditingController _teleChatIdController;
  
  String? _logoPath;
  int? _idToko;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initControllers();
    _loadTokoData();
  }

  void _initControllers() {
    _namaController = TextEditingController();
    _alamatController = TextEditingController();
    _teleponController = TextEditingController();
    _sloganController = TextEditingController();
    _tiktokController = TextEditingController();
    _instagramController = TextEditingController();
    _facebookController = TextEditingController();
    _webController = TextEditingController();
    _teleTokenController = TextEditingController();
    _teleChatIdController = TextEditingController();
  }

  Future<void> _loadTokoData() async {
    final data = await _dbHelper.getToko();
    if (data != null) {
      final toko = TokoModel.fromMap(data);
      setState(() {
        _idToko = toko.idToko;
        _namaController.text = toko.namaToko ?? '';
        _alamatController.text = toko.alamat ?? '';
        _teleponController.text = toko.telepon ?? '';
        _sloganController.text = toko.slogan ?? '';
        _tiktokController.text = toko.tiktok ?? '';
        _instagramController.text = toko.instagram ?? '';
        _facebookController.text = toko.facebook ?? '';
        _webController.text = toko.web ?? '';
        _teleTokenController.text = toko.telegramToken ?? '';
        _teleChatIdController.text = toko.telegramChatId ?? '';
        _logoPath = toko.logo;
      });
    }
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _teleponController.dispose();
    _sloganController.dispose();
    _tiktokController.dispose();
    _instagramController.dispose();
    _facebookController.dispose();
    _webController.dispose();
    _teleTokenController.dispose();
    _teleChatIdController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() => _logoPath = pickedFile.path);
    }
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickLogo(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickLogo(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _saveData() async {
    if (_formKey.currentState!.validate()) {
      final toko = TokoModel(
        idToko: _idToko,
        namaToko: _namaController.text,
        alamat: _alamatController.text,
        telepon: _teleponController.text,
        slogan: _sloganController.text,
        logo: _logoPath,
        tiktok: _tiktokController.text,
        instagram: _instagramController.text,
        facebook: _facebookController.text,
        web: _webController.text,
        telegramToken: _teleTokenController.text,
        telegramChatId: _teleChatIdController.text,
      );

      if (_idToko == null) {
        await _dbHelper.insertToko(toko.toMap());
      } else {
        await _dbHelper.updateToko(toko.toMap());
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengaturan toko berhasil disimpan!'), backgroundColor: Colors.green),
        );
        _loadTokoData();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PENGATURAN TOKO', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLogoPicker(),
                    const SizedBox(height: 30),
                    _buildSectionTitle('Informasi Dasar'),
                    _buildTextField(_namaController, 'Nama Toko', Icons.store, isRequired: true),
                    _buildTextField(_sloganController, 'Slogan Toko', Icons.auto_awesome),
                    _buildTextField(_alamatController, 'Alamat Lengkap', Icons.location_on, maxLines: 2),
                    _buildTextField(_teleponController, 'Nomor Telepon', Icons.phone, isNumber: true),
                    
                    const SizedBox(height: 20),
                    _buildSectionTitle('Media Sosial'),
                    _buildTextField(_tiktokController, 'TikTok', Icons.video_library),
                    _buildTextField(_instagramController, 'Instagram', Icons.camera_alt),
                    _buildTextField(_facebookController, 'Facebook', Icons.facebook),
                    _buildTextField(_webController, 'Website', Icons.language),

                    const SizedBox(height: 20),
                    _buildSectionTitle('Integrasi Telegram (Notifikasi)'),
                    _buildTextField(_teleTokenController, 'Telegram Bot Token', Icons.token),
                    _buildTextField(_teleChatIdController, 'Telegram Chat ID', Icons.chat),

                    const SizedBox(height: 40),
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
                        child: const Text('SIMPAN PERUBAHAN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLogoPicker() {
    return Center(
      child: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: _logoPath != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(File(_logoPath!), fit: BoxFit.cover),
                  )
                : const Icon(Icons.store_outlined, size: 60, color: Colors.grey),
          ),
          TextButton.icon(
            onPressed: _showPickerOptions,
            icon: const Icon(Icons.add_a_photo),
            label: const Text('Ganti Logo Toko'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15, top: 10),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 14, letterSpacing: 1.1),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isRequired = false, bool isNumber = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        maxLines: maxLines,
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) return '$label wajib diisi';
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
