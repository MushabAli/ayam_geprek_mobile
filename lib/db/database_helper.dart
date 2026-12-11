import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('ayam_geprek_bejo.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Tabel Users (2 Role: kasir & manajerial)
    await db.execute('''
      CREATE TABLE users (
        id_user INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_lengkap TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        role TEXT NOT NULL
      )
    ''');

    // 2. Tabel Sesi Kas Harian
    await db.execute('''
      CREATE TABLE sesi_kas (
        id_sesi INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        modal_awal REAL NOT NULL DEFAULT 500000,
        uang_fisik_tutup REAL,
        selisih_kas REAL,
        catatan_selisih TEXT,
        status TEXT NOT NULL DEFAULT 'Buka'
      )
    ''');

    // 3. Tabel Menu Produk Jualan
    await db.execute('''
      CREATE TABLE menu (
        id_menu INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_menu TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga REAL NOT NULL,
        stok INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // 4. Tabel Master Bahan Baku (Inventori SIM)
    await db.execute('''
      CREATE TABLE bahan_baku (
        id_bahan INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_bahan TEXT NOT NULL UNIQUE,
        satuan TEXT NOT NULL,
        stok_awal REAL NOT NULL DEFAULT 0,
        stok_masuk REAL NOT NULL DEFAULT 0,
        stok_keluar REAL NOT NULL DEFAULT 0,
        penyesuaian REAL NOT NULL DEFAULT 0,
        stok_akhir REAL NOT NULL DEFAULT 0,
        stok_minimum REAL NOT NULL DEFAULT 1
      )
    ''');

    // 5. Tabel Resep Menu (Pemakaian bahan per 1 porsi)
    await db.execute('''
      CREATE TABLE resep_menu (
        id_resep INTEGER PRIMARY KEY AUTOINCREMENT,
        id_menu INTEGER NOT NULL,
        id_bahan INTEGER NOT NULL,
        takaran_per_porsi REAL NOT NULL,
        FOREIGN KEY (id_menu) REFERENCES menu(id_menu) ON DELETE CASCADE,
        FOREIGN KEY (id_bahan) REFERENCES bahan_baku(id_bahan) ON DELETE CASCADE
      )
    ''');

    // 6. Tabel Transaksi & Detail Transaksi
    await db.execute('''
      CREATE TABLE transaksi (
        id_transaksi INTEGER PRIMARY KEY AUTOINCREMENT,
        id_sesi INTEGER NOT NULL,
        no_struk TEXT NOT NULL,
        tanggal TEXT NOT NULL,
        total_bayar REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        uang_diterima REAL NOT NULL,
        kembalian REAL NOT NULL,
        FOREIGN KEY (id_sesi) REFERENCES sesi_kas(id_sesi)
      )
    ''');

    await db.execute('''
      CREATE TABLE detail_transaksi (
        id_detail INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_menu INTEGER NOT NULL,
        nama_menu TEXT NOT NULL,
        qty INTEGER NOT NULL,
        harga_satuan REAL NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi) REFERENCES transaksi(id_transaksi) ON DELETE CASCADE
      )
    ''');

    // 7. Tabel Pengeluaran & Pembelian Bahan
    await db.execute('''
      CREATE TABLE pengeluaran (
        id_pengeluaran INTEGER PRIMARY KEY AUTOINCREMENT,
        id_sesi INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        kategori TEXT NOT NULL,
        keterangan TEXT NOT NULL,
        nominal REAL NOT NULL,
        FOREIGN KEY (id_sesi) REFERENCES sesi_kas(id_sesi)
      )
    ''');

    // 8. Tabel Audit Logs Penyesuaian Stok
    await db.execute('''
      CREATE TABLE audit_logs (
        id_audit INTEGER PRIMARY KEY AUTOINCREMENT,
        id_bahan INTEGER,
        nama_bahan TEXT,
        tanggal TEXT NOT NULL,
        aksi TEXT NOT NULL,
        nilai_sistem REAL NOT NULL,
        nilai_fisik REAL NOT NULL,
        selisih REAL NOT NULL,
        alasan TEXT NOT NULL,
        status_persetujuan TEXT NOT NULL DEFAULT 'Menunggu Persetujuan'
      )
    ''');

    await _seedInitialData(db);
    return null;
  }

  Future<void> _seedInitialData(Database db) async {
    // Seed 2 Akun Default
    await db.insert('users', {
      'nama_lengkap': 'Karyawan Kasir',
      'username': 'kasir',
      'password': '123',
      'role': 'kasir',
    });
    await db.insert('users', {
      'nama_lengkap': 'Fajar (Manajer / Pemilik)',
      'username': 'manajer',
      'password': '123',
      'role': 'manajerial',
    });

    // Seed 8 Bahan Baku Sesuai Inventori SIM
    final bahanList = [
      {'nama_bahan': 'Ayam Potong', 'satuan': 'kg', 'stok': 10.0, 'min': 3.0},
      {'nama_bahan': 'Beras', 'satuan': 'kg', 'stok': 15.0, 'min': 5.0},
      {'nama_bahan': 'Tepung Bumbu', 'satuan': 'kg', 'stok': 5.0, 'min': 1.5},
      {'nama_bahan': 'Cabai Rawit', 'satuan': 'kg', 'stok': 3.0, 'min': 1.0},
      {'nama_bahan': 'Minyak Goreng', 'satuan': 'liter', 'stok': 10.0, 'min': 3.0},
      {'nama_bahan': 'Keju Lembaran', 'satuan': 'lembar', 'stok': 50.0, 'min': 15.0},
      {'nama_bahan': 'Teh Celup', 'satuan': 'pcs', 'stok': 100.0, 'min': 25.0},
      {'nama_bahan': 'Gula Pasir', 'satuan': 'kg', 'stok': 5.0, 'min': 1.5},
    ];

    final Map<String, int> idBahanMap = {};
    for (var b in bahanList) {
      int id = await db.insert('bahan_baku', {
        'nama_bahan': b['nama_bahan'],
        'satuan': b['satuan'],
        'stok_awal': b['stok'],
        'stok_akhir': b['stok'],
        'stok_minimum': b['min'],
      });
      idBahanMap[b['nama_bahan'] as String] = id;
    }

    // Seed Menu Utama Ayam Geprek Bejo
    int idGeprekOri = await db.insert('menu', {
      'nama_menu': 'Ayam Geprek Original',
      'kategori': 'Makanan',
      'harga': 13000.0,
      'stok': 40,
    });
    int idGeprekKeju = await db.insert('menu', {
      'nama_menu': 'Ayam Geprek Keju',
      'kategori': 'Makanan',
      'harga': 16000.0,
      'stok': 30,
    });
    int idEsTeh = await db.insert('menu', {
      'nama_menu': 'Es Teh Manis',
      'kategori': 'Minuman',
      'harga': 4000.0,
      'stok': 80,
    });

    // Seed Resep Baku per Porsi
    await db.insert('resep_menu', {'id_menu': idGeprekOri, 'id_bahan': idBahanMap['Ayam Potong'], 'takaran_per_porsi': 0.15});
    await db.insert('resep_menu', {'id_menu': idGeprekOri, 'id_bahan': idBahanMap['Beras'], 'takaran_per_porsi': 0.12});
    await db.insert('resep_menu', {'id_menu': idGeprekOri, 'id_bahan': idBahanMap['Cabai Rawit'], 'takaran_per_porsi': 0.02});

    await db.insert('resep_menu', {'id_menu': idGeprekKeju, 'id_bahan': idBahanMap['Ayam Potong'], 'takaran_per_porsi': 0.15});
    await db.insert('resep_menu', {'id_menu': idGeprekKeju, 'id_bahan': idBahanMap['Beras'], 'takaran_per_porsi': 0.12});
    await db.insert('resep_menu', {'id_menu': idGeprekKeju, 'id_bahan': idBahanMap['Keju Lembaran'], 'takaran_per_porsi': 1.0});

    await db.insert('resep_menu', {'id_menu': idEsTeh, 'id_bahan': idBahanMap['Teh Celup'], 'takaran_per_porsi': 1.0});
    await db.insert('resep_menu', {'id_menu': idEsTeh, 'id_bahan': idBahanMap['Gula Pasir'], 'takaran_per_porsi': 0.025});
    return null;
  }

  // ==================== AUTH ====================
  Future?> login(String username, String password) async {
    final db = await database;
    final res = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username.trim(), password],
      limit: 1,
    );
    return res.isNotEmpty ? res.first : null;
  }

  // ==================== SESI KAS HARIAN ====================
  Future?> getSesiAktif() async {
    final db = await database;
    final res = await db.query('sesi_kas', where: "status = 'Buka'", orderBy: 'id_sesi DESC', limit: 1);
    return res.isNotEmpty ? res.first : null;
  }

  Future<void> bukaSesiKas(double modalAwal) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('sesi_kas', {
        'tanggal': DateTime.now().toIso8601String(),
        'modal_awal': modalAwal,
        'status': 'Buka',
      });
      // Carry-over stok akhir kemarin -> stok awal hari ini
      await txn.rawUpdate('''
        UPDATE bahan_baku
        SET stok_awal = stok_akhir, stok_masuk = 0, stok_keluar = 0, penyesuaian = 0
      ''');
    });
    return null;
  }

  Future> Future<Map<String, double>> getRingkasanKasSesi(int idSesi, double modalAwal) async {
    final db = await database;
    final trxTunai = await db.rawQuery(
      "SELECT COALESCE(SUM(total_bayar), 0) AS total FROM transaksi WHERE id_sesi = ? AND metode_pembayaran = 'Tunai'",
      [idSesi],
    );
    final trxNonTunai = await db.rawQuery(
      "SELECT COALESCE(SUM(total_bayar), 0) AS total FROM transaksi WHERE id_sesi = ? AND metode_pembayaran != 'Tunai'",
      [idSesi],
    );
    final outKas = await db.rawQuery(
      "SELECT COALESCE(SUM(nominal), 0) AS total FROM pengeluaran WHERE id_sesi = ?",
      [idSesi],
    );

    final tunai = (trxTunai.first['total'] as num).toDouble();
    final nonTunai = (trxNonTunai.first['total'] as num).toDouble();
    final keluar = (outKas.first['total'] as num).toDouble();
    final saldoKasSistem = modalAwal + tunai - keluar;

    return {
      'modal_awal': modalAwal,
      'tunai': tunai,
      'non_tunai': nonTunai,
      'pengeluaran': keluar,
      'saldo_kas_sistem': saldoKasSistem,
    };
  }

  Future<void> tutupSesiKas(int idSesi, double uangFisik, double saldoSistem, String catatan) async {
    final db = await database;
    final selisih = uangFisik - saldoSistem;
    await db.update(
      'sesi_kas',
      {
        'uang_fisik_tutup': uangFisik,
        'selisih_kas': selisih,
        'catatan_selisih': catatan,
        'status': 'Tutup',
      },
      where: 'id_sesi = ?',
      whereArgs: [idSesi],
    );
    return null;
  }

  // ==================== TRANSAKSI KASIR + POTONG RESEP OTOMATIS ====================
  Future<String> prosesTransaksi({
    required List> keranjang, // [{id_menu, nama_menu, harga, qty}]
    required String metodePembayaran,
    required double uangDiterima,
  }) async {
    final db = await database;
    final sesi = await getSesiAktif();
    if (sesi == null) {
      throw Exception('Sesi Kas Harian belum dibuka!');
    }
    final int idSesi = sesi['id_sesi'] as int;

    return await db.transaction((txn) async {
      double totalBayar = 0;
      final Map<int, double> kebutuhanBahan = {};

      for (var item in keranjang) {
        final int idMenu = item['id_menu'] as int;
        final int qty = item['qty'] as int;

        final menuRows = await txn.query('menu', where: 'id_menu = ?', whereArgs: [idMenu]);
        if (menuRows.isEmpty || (menuRows.first['stok'] as int) < qty) {
          throw Exception("Stok menu '${item['nama_menu']}' tidak mencukupi.");
        }

        final double harga = (menuRows.first['harga'] as num).toDouble();
        totalBayar += harga * qty;

        // Hitung pemakaian bahan baku dari resep_menu
        final resepRows = await txn.query('resep_menu', where: 'id_menu = ?', whereArgs: [idMenu]);
        for (var r in resepRows) {
          final int idBahan = r['id_bahan'] as int;
          final double takaran = (r['takaran_per_porsi'] as num).toDouble();
          kebutuhanBahan[idBahan] = (kebutuhanBahan[idBahan] ?? 0) + (takaran * qty);
        }
      }

      // Validasi kecukupan stok bahan baku
      for (var entry in kebutuhanBahan.entries) {
        final bRows = await txn.query('bahan_baku', where: 'id_bahan = ?', whereArgs: [entry.key]);
        final double stokAkhir = (bRows.first['stok_akhir'] as num).toDouble();
        if (stokAkhir < entry.value) {
          throw Exception("Bahan baku '${bRows.first['nama_bahan']}' tidak mencukupi (Butuh ${entry.value}, Sisa $stokAkhir).");
        }
      }

      if (metodePembayaran == 'Tunai' && uangDiterima < totalBayar) {
        throw Exception('Uang tunai kurang dari total bayar.');
      }

      final double kembalian = metodePembayaran == 'Tunai' ? (uangDiterima - totalBayar) : 0;
      final String noStruk = 'TRX-${DateTime.now().millisecondsSinceEpoch}';
      final String nowStr = DateTime.now().toIso8601String();

      final int idTrx = await txn.insert('transaksi', {
        'id_sesi': idSesi,
        'no_struk': noStruk,
        'tanggal': nowStr,
        'total_bayar': totalBayar,
        'metode_pembayaran': metodePembayaran,
        'uang_diterima': uangDiterima,
        'kembalian': kembalian,
      });

      for (var item in keranjang) {
        final int idMenu = item['id_menu'] as int;
        final int qty = item['qty'] as int;
        final double harga = (item['harga'] as num).toDouble();

        await txn.insert('detail_transaksi', {
          'id_transaksi': idTrx,
          'id_menu': idMenu,
          'nama_menu': item['nama_menu'],
          'qty': qty,
          'harga_satuan': harga,
          'subtotal': harga * qty,
        });

        await txn.rawUpdate('UPDATE menu SET stok = stok - ? WHERE id_menu = ?', [qty, idMenu]);
      }

      for (var entry in kebutuhanBahan.entries) {
        await txn.rawUpdate(
          'UPDATE bahan_baku SET stok_keluar = stok_keluar + ?, stok_akhir = stok_akhir - ? WHERE id_bahan = ?',
          [entry.value, entry.value, entry.key],
        );
      }

      return noStruk;
    });
  }

  // ==================== PEMBELIAN BAHAN (+STOK / -KAS) ====================
  Future<void> beliBahanBaku({
    required int idBahan,
    required String namaBahan,
    required double qtyBeli,
    required double totalBiaya,
    required String keterangan,
  }) async {
    final db = await database;
    final sesi = await getSesiAktif();
    if (sesi == null) throw Exception('Buka sesi kas harian terlebih dahulu.');
    final int idSesi = sesi['id_sesi'] as int;

    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE bahan_baku SET stok_masuk = stok_masuk + ?, stok_akhir = stok_akhir + ? WHERE id_bahan = ?',
        [qtyBeli, qtyBeli, idBahan],
      );
      await txn.insert('pengeluaran', {
        'id_sesi': idSesi,
        'tanggal': DateTime.now().toIso8601String(),
        'kategori': 'Belanja Bahan Baku',
        'keterangan': '$namaBahan ($qtyBeli) - $keterangan',
        'nominal': totalBiaya,
      });
    });
    return null;
  }

  // ==================== PENYESUAIAN STOK + AUDIT LOG ====================
  Future<void> sesuaikanStokFisik({
    required int idBahan,
    required String namaBahan,
    required double stokSistem,
    required double stokFisik,
    required String alasan,
  }) async {
    final db = await database;
    final double selisih = stokFisik - stokSistem;

    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE bahan_baku SET penyesuaian = penyesuaian + ?, stok_akhir = ? WHERE id_bahan = ?',
        [selisih, stokFisik, idBahan],
      );
      await txn.insert('audit_logs', {
        'id_bahan': idBahan,
        'nama_bahan': namaBahan,
        'tanggal': DateTime.now().toIso8601String(),
        'aksi': 'Penyesuaian Stok Fisik',
        'nilai_sistem': stokSistem,
        'nilai_fisik': stokFisik,
        'selisih': selisih,
        'alasan': alasan,
        'status_persetujuan': 'Menunggu Persetujuan',
      });
    });
    return null;
  }
}