import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'kasir_database.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    // Tabel Profil Toko
    await db.execute('''
      CREATE TABLE TOKO (
          id_toko INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_toko TEXT,
          alamat TEXT,
          telepon TEXT,
          slogan TEXT,
          logo TEXT,
          tiktok TEXT,
          instagram TEXT,
          facebook TEXT,
          web TEXT,
          telegram_token TEXT,
          telegram_chat_id TEXT
      )
    ''');

    // Tabel Pengguna
    await db.execute('''
      CREATE TABLE USER (
          id_user INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_user TEXT,
          username TEXT UNIQUE,
          password TEXT,
          role TEXT
      )
    ''');

    // Tabel Master Barang
    await db.execute('''
      CREATE TABLE BARANG (
          id_barang INTEGER PRIMARY KEY AUTOINCREMENT,
          kode_barcode TEXT,
          nama_barang TEXT,
          harga_beli INTEGER,
          harga_jual INTEGER,
          stok INTEGER,
          foto TEXT,
          kategori TEXT
      )
    ''');

    // Tabel Header Transaksi
    await db.execute('''
      CREATE TABLE TRANSAKSI (
          id_transaksi INTEGER PRIMARY KEY AUTOINCREMENT,
          nomor_transaksi TEXT,
          id_toko INTEGER,
          id_kasir INTEGER,
          tgl_transaksi TEXT,
          total_harga INTEGER,
          bayar INTEGER,
          kembalian INTEGER,
          status TEXT DEFAULT 'SUKSES',
          FOREIGN KEY (id_toko) REFERENCES TOKO (id_toko),
          FOREIGN KEY (id_kasir) REFERENCES USER (id_user)
      )
    ''');

    // Tabel Detail Item Transaksi
    await db.execute('''
      CREATE TABLE DETAIL_TRANSAKSI (
          id_detail INTEGER PRIMARY KEY AUTOINCREMENT,
          id_transaksi INTEGER,
          id_barang INTEGER,
          jumlah INTEGER,
          harga_at_time INTEGER,
          subtotal INTEGER,
          FOREIGN KEY (id_transaksi) REFERENCES TRANSAKSI (id_transaksi),
          FOREIGN KEY (id_barang) REFERENCES BARANG (id_barang)
      )
    ''');

    // Akun Admin Default
    await db.insert('USER', {
      'nama_user': 'Administrator',
      'username': 'admin',
      'password': 'admin123',
      'role': 'ADMIN'
    });
  }

  // --- CRUD Operations for TOKO ---
  Future<int> insertToko(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert('TOKO', row);
  }

  Future<List<Map<String, dynamic>>> queryAllToko() async {
    Database db = await database;
    return await db.query('TOKO');
  }

  Future<Map<String, dynamic>?> getToko() async {
    Database db = await database;
    List<Map<String, dynamic>> res = await db.query('TOKO', limit: 1);
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> updateToko(Map<String, dynamic> row) async {
    Database db = await database;
    int id = row['id_toko'];
    return await db.update('TOKO', row, where: 'id_toko = ?', whereArgs: [id]);
  }

  // --- CRUD Operations for USER ---
  Future<int> insertUser(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert('USER', row);
  }

  Future<Map<String, dynamic>?> login(String username, String password) async {
    Database db = await database;
    List<Map<String, dynamic>> res = await db.query('USER',
        where: 'username = ? AND password = ?', whereArgs: [username, password]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<List<Map<String, dynamic>>> queryAllUsers() async {
    Database db = await database;
    return await db.query('USER', orderBy: 'id_user DESC');
  }

  Future<int> updateUser(Map<String, dynamic> row) async {
    Database db = await database;
    int id = row['id_user'];
    return await db.update('USER', row, where: 'id_user = ?', whereArgs: [id]);
  }

  Future<int> deleteUser(int id) async {
    Database db = await database;
    return await db.delete('USER', where: 'id_user = ?', whereArgs: [id]);
  }

  // --- CRUD Operations for BARANG ---
  Future<int> insertBarang(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert('BARANG', row);
  }

  Future<List<Map<String, dynamic>>> queryAllBarang() async {
    Database db = await database;
    return await db.query('BARANG', orderBy: 'id_barang DESC');
  }

  Future<List<Map<String, dynamic>>> searchBarang(String query) async {
    Database db = await database;
    return await db.query(
      'BARANG',
      where: 'nama_barang LIKE ? OR kode_barcode LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'id_barang DESC',
    );
  }

  Future<Map<String, dynamic>> getBarangStats() async {
    Database db = await database;
    var totalJenis = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM BARANG')) ?? 0;
    var totalStok = Sqflite.firstIntValue(await db.rawQuery('SELECT SUM(stok) FROM BARANG')) ?? 0;
    return {
      'total_jenis': totalJenis,
      'total_stok': totalStok,
    };
  }

  Future<int> updateBarang(Map<String, dynamic> row) async {
    Database db = await database;
    int id = row['id_barang'];
    return await db.update('BARANG', row, where: 'id_barang = ?', whereArgs: [id]);
  }

  Future<int> deleteBarang(int id) async {
    Database db = await database;
    return await db.delete('BARANG', where: 'id_barang = ?', whereArgs: [id]);
  }

  // --- TRANSACTION Logic ---
  Future<int> insertTransaksi(Map<String, dynamic> transaksi, List<Map<String, dynamic>> detailItems) async {
    Database db = await database;
    return await db.transaction((txn) async {
      // 1. Insert Header Transaksi
      int transaksiId = await txn.insert('TRANSAKSI', transaksi);

      // 2. Insert Detail Items and Update Stock
      for (var item in detailItems) {
        item['id_transaksi'] = transaksiId;
        await txn.insert('DETAIL_TRANSAKSI', item);

        // Update Stock
        await txn.execute('''
          UPDATE BARANG SET stok = stok - ? WHERE id_barang = ?
        ''', [item['jumlah'], item['id_barang']]);
      }
      return transaksiId;
    });
  }

  Future<List<Map<String, dynamic>>> queryTransaksiWithDetails() async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT t.*, u.nama_user as nama_kasir
      FROM TRANSAKSI t
      JOIN USER u ON t.id_kasir = u.id_user
      ORDER BY t.id_transaksi DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> queryDetailItems(int idTransaksi) async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT d.*, b.nama_barang, b.kode_barcode
      FROM DETAIL_TRANSAKSI d
      JOIN BARANG b ON d.id_barang = b.id_barang
      WHERE d.id_transaksi = ?
    ''', [idTransaksi]);
  }

  Future<void> cancelTransaksi(int idTransaksi) async {
    Database db = await database;
    await db.transaction((txn) async {
      // 1. Get transaction status
      List<Map<String, dynamic>> res = await txn.query('TRANSAKSI', where: 'id_transaksi = ?', whereArgs: [idTransaksi]);
      if (res.isEmpty || res.first['status'] == 'BATAL') return;

      // 2. Update status to BATAL
      await txn.update('TRANSAKSI', {'status': 'BATAL'}, where: 'id_transaksi = ?', whereArgs: [idTransaksi]);

      // 3. Revert Stock
      List<Map<String, dynamic>> items = await txn.query('DETAIL_TRANSAKSI', where: 'id_transaksi = ?', whereArgs: [idTransaksi]);
      for (var item in items) {
        await txn.execute('''
          UPDATE BARANG SET stok = stok + ? WHERE id_barang = ?
        ''', [item['jumlah'], item['id_barang']]);
      }
    });
  }

  Future<Map<String, dynamic>> getReportData({String? startDate, String? endDate}) async {
    Database db = await database;
    
    String dateFilter = "";
    List<dynamic> args = [];
    if (startDate != null && endDate != null) {
      dateFilter = "AND t.tgl_transaksi BETWEEN ? AND ?";
      args = [startDate, endDate];
    }

    // 1. Total Omzet
    var omzetRes = await db.rawQuery("SELECT SUM(total_harga) as total FROM TRANSAKSI t WHERE status = 'SUKSES' $dateFilter", args);
    int omzet = (omzetRes.first['total'] as num?)?.toInt() ?? 0;

    // 2. Total Transaksi
    var trxCountRes = await db.rawQuery("SELECT COUNT(*) as count FROM TRANSAKSI t WHERE status = 'SUKSES' $dateFilter", args);
    int trxCount = (trxCountRes.first['count'] as num?)?.toInt() ?? 0;

    // 3. Total Modal (Cost of Goods Sold)
    var modalRes = await db.rawQuery('''
      SELECT SUM(b.harga_beli * d.jumlah) as total_modal
      FROM DETAIL_TRANSAKSI d
      JOIN BARANG b ON d.id_barang = b.id_barang
      JOIN TRANSAKSI t ON d.id_transaksi = t.id_transaksi
      WHERE t.status = 'SUKSES' $dateFilter
    ''', args);
    int modal = (modalRes.first['total_modal'] as num?)?.toInt() ?? 0;

    // 4. Total Laba (Profit)
    int laba = omzet - modal;

    // 5. Penjualan per Kategori
    var kategoriRes = await db.rawQuery('''
      SELECT b.kategori, SUM(d.subtotal) as total
      FROM DETAIL_TRANSAKSI d
      JOIN BARANG b ON d.id_barang = b.id_barang
      JOIN TRANSAKSI t ON d.id_transaksi = t.id_transaksi
      WHERE t.status = 'SUKSES' $dateFilter
      GROUP BY b.kategori
      ORDER BY total DESC
    ''', args);

    // 6. Barang Terlaris (Top 5)
    var terlarisRes = await db.rawQuery('''
      SELECT b.nama_barang, SUM(d.jumlah) as total_qty
      FROM DETAIL_TRANSAKSI d
      JOIN BARANG b ON d.id_barang = b.id_barang
      JOIN TRANSAKSI t ON d.id_transaksi = t.id_transaksi
      WHERE t.status = 'SUKSES' $dateFilter
      GROUP BY d.id_barang
      ORDER BY total_qty DESC
      LIMIT 5
    ''', args);

    return {
      'omzet': omzet,
      'modal': modal,
      'laba': laba,
      'trx_count': trxCount,
      'kategori': kategoriRes,
      'terlaris': terlarisRes,
    };
  }
}
