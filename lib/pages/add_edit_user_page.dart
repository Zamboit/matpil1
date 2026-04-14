import 'package:flutter/material.dart';
import '../database_helper.dart';
import '../models/user_model.dart';

class AddEditUserPage extends StatefulWidget {
  final UserModel? user;
  const AddEditUserPage({super.key, this.user});

  @override
  State<AddEditUserPage> createState() => _AddEditUserPageState();
}

class _AddEditUserPageState extends State<AddEditUserPage> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  late TextEditingController _namaController;
  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  String _selectedRole = 'KASIR';

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.user?.namaUser);
    _usernameController = TextEditingController(text: widget.user?.username);
    _passwordController = TextEditingController(text: widget.user?.password);
    if (widget.user != null) {
      _selectedRole = widget.user!.role ?? 'KASIR';
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _saveData() async {
    if (_formKey.currentState!.validate()) {
      final user = UserModel(
        idUser: widget.user?.idUser,
        namaUser: _namaController.text,
        username: _usernameController.text,
        password: _passwordController.text,
        role: _selectedRole,
      );

      try {
        if (widget.user == null) {
          await _dbHelper.insertUser(user.toMap());
        } else {
          await _dbHelper.updateUser(user.toMap());
        }
        if (mounted) Navigator.pop(context, true);
      } catch (e) {
        if (e.toString().contains('UNIQUE constraint failed')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Username sudah terdaftar!'), backgroundColor: Colors.red),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menyimpan: $e')),
          );
        }
      }
    }
  }

  void _deleteUser() async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus User?'),
        content: const Text('Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.deleteUser(widget.user!.idUser!);
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.user == null ? 'TAMBAH USER' : 'EDIT USER'),
        actions: [
          if (widget.user != null)
            IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: _deleteUser),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_namaController, 'Nama Lengkap', Icons.person_outline, isRequired: true),
              _buildTextField(_usernameController, 'Username', Icons.alternate_email, isRequired: true),
              _buildTextField(_passwordController, 'Password', Icons.lock_outline, isRequired: true, isPassword: true),
              const SizedBox(height: 10),
              _buildRoleDropdown(),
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
                  child: Text(
                    widget.user == null ? 'SIMPAN USER' : 'UPDATE USER',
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

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isRequired = false, bool isPassword = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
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

  Widget _buildRoleDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedRole,
      onChanged: (val) => setState(() => _selectedRole = val!),
      items: ['ADMIN', 'KASIR'].map((role) {
        return DropdownMenuItem(value: role, child: Text(role));
      }).toList(),
      decoration: InputDecoration(
        labelText: 'Role User',
        prefixIcon: const Icon(Icons.security),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}
