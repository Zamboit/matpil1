import 'package:flutter/material.dart';
import '../database_helper.dart';
import '../models/user_model.dart';
import 'add_edit_user_page.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<UserModel> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    final data = await _dbHelper.queryAllUsers();
    setState(() {
      _users = data.map((item) => UserModel.fromMap(item)).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('MANAJEMEN USER', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _users.isEmpty
              ? const Center(child: Text('Belum ada user terdaftar'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    final bool isAdmin = user.role?.toUpperCase() == 'ADMIN';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isAdmin ? Colors.indigo : Colors.orange,
                          child: Icon(
                            isAdmin ? Icons.admin_panel_settings : Icons.person,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(user.namaUser ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Username: ${user.username} • Role: ${user.role}'),
                        trailing: const Icon(Icons.edit_outlined, color: Colors.grey),
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddEditUserPage(user: user),
                            ),
                          );
                          if (result == true) _loadUsers();
                        },
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddEditUserPage(),
            ),
          );
          if (result == true) _loadUsers();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
