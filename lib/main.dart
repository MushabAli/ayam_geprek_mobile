import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db/database_helper.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AyamGeprekBejoApp());
}

final rupiahFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

class AyamGeprekBejoApp extends StatelessWidget {
  const AyamGeprekBejoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ayam Geprek Bejo — SIM & Kasir',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFAF7F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC85A32),
          primary: const Color(0xFFC85A32),
          secondary: const Color(0xFF2C1E16),
        ),
      ),
      home: const LoginPage(),
    );
  }
}

// ==================== 1. HALAMAN LOGIN ====================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String? _error;

  Future<void> _handleLogin() async {
    final user = await DatabaseHelper.instance.login(_userCtrl.text, _passCtrl.text);
    if (!mounted) return;
    if (user != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MainNavigationPage(user: user)),
      );
    } else {
      setState(() => _error = 'Username atau kata sandi salah.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFFC85A32),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.restaurant, color: Colors.white, size: 32),
                    ),
                    const SizedBox(height: 12),
                    const Text('Ayam Geprek Bejo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF2C1E16))),
                    const Text('POS & Sistem Informasi Manajemen (Offline SQLite)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 20),
                    if (_error != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                        child: Text(_error!, style: TextStyle(color: Colors.red.shade800, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    TextField(
                      controller: _userCtrl,
                      decoration: InputDecoration(
                        labelText: 'Username (kasir / manajer)',
                        prefixIcon: const Icon(Icons.person),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Kata Sandi (123)',
                        prefixIcon: const Icon(Icons.lock),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: _handleLogin,
                        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: const Text('Masuk ke Sistem', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Akun Default (Password: 123)\n• kasir (Hanya Operasional TPS)\n• manajer (Full Akses + MIS & Audit)',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== 2. NAVIGASI UTAMA BERBASIS ROLE ====================
class MainNavigationPage extends StatefulWidget {
  final Map<String, dynamic> user;
  const MainNavigationPage({super.key, required this.user});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final bool isManajerial = widget.user['role'] == 'manajerial';

    final List<Widget> pages = [
      const KasirScreen(),
      const SesiKasScreen(),
      if (isManajerial) const BahanBakuScreen(),
      if (isManajerial) const LaporanMisScreen(),
    ];

    final List<NavigationDestination> destinations = [
      const NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Kasir'),
      const NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Sesi Kas'),
      if (isManajerial) const NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Bahan Baku'),
      if (isManajerial) const NavigationDestination(icon: Icon(Icons.analytics), label: 'Laporan MIS'),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C1E16),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ayam Geprek Bejo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(
              '${widget.user['nama_lengkap']} • Role: ${widget.user['role'].toString().toUpperCase()}',
              style: const TextStyle(fontSize: 11, color: Colors.amberAccent),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
            },
          ),
        ],
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: destinations,
      ),
    );
  }
}

// ==================== 3. MODUL KASIR / TPS ====================
class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  List> _menuList = [];
  final Map<int, Map<String, dynamic>> _keranjang = {};
  String _metode = 'Tunai';
  final _uangCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    final db = await DatabaseHelper.instance.database;
    final res = await db.query('menu', orderBy: 'nama_menu ASC');
    if (mounted) setState(() => _menuList = res);
  }

  double get _totalBayar {
    double total = 0;
    for (var item in _keranjang.values) {
      total += (item['harga'] as num).toDouble() * (item['qty'] as int);
    }
    return total;
  }

  void _tambahKeKeranjang(Map<String, dynamic> menu) {
    final int id = menu['id_menu'] as int;
    final int stok = menu['stok'] as int;
    final int qtySekarang = _keranjang[id]?['qty'] ?? 0;

    if (qtySekarang + 1 > stok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stok menu tidak mencukupi!')));
      return;
    }

    setState(() {
      _keranjang[id] = {
        'id_menu': id,
        'nama_menu': menu['nama_menu'],
        'harga': menu['harga'],
        'qty': qtySekarang + 1,
      };
    });
  }

  Future<void> _bayar() async {
    if (_keranjang.isEmpty) return;
    final double uang = _metode == 'Tunai' ? (double.tryParse(_uangCtrl.text) ?? 0) : _totalBayar;

    try {
      final noStruk = await DatabaseHelper.instance.prosesTransaksi(
        keranjang: _keranjang.values.toList(),
        metodePembayaran: _metode,
        uangDiterima: uang,
      );
      if (!mounted) return;
      setState(() {
        _keranjang.clear();
        _uangCtrl.clear();
      });
      await _loadMenu();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: Colors.green.shade700, content: Text('Transaksi Berhasil! No Struk: $noStruk')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: Colors.red.shade700, content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _menuList.length,
            itemBuilder: (ctx, i) {
              final m = _menuList[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(m['nama_menu'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${rupiahFormat.format(m['harga'])} • Sisa porsi: ${m['stok']}'),
                  trailing: FilledButton.icon(
                    onPressed: (m['stok'] as int) > 0 ? () => _tambahKeKeranjang(m) : null,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text('${_keranjang[m['id_menu']]?['qty'] ?? 0}'),
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Tagihan:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(rupiahFormat.format(_totalBayar), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFFC85A32))),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  DropdownButton<String>(
                    value: _metode,
                    items: const [
                      DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                      DropdownMenuItem(value: 'QRIS', child: Text('QRIS / Non-Tunai')),
                    ],
                    onChanged: (val) => setState(() => _metode = val!),
                  ),
                  const SizedBox(width: 10),
                  if (_metode == 'Tunai')
                    Expanded(
                      child: TextField(
                        controller: _uangCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Uang Diterima (Rp)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    )
                  else
                    const Expanded(child: Text('Otomatis masuk saldo Non-Tunai', style: TextStyle(fontSize: 12, color: Colors.blueGrey))),
                  const SizedBox(width: 10),
                  FilledButton(onPressed: _bayar, child: const Text('Bayar')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ==================== 4. MODUL SESI KAS HARIAN ====================
class SesiKasScreen extends StatefulWidget {
  const SesiKasScreen({super.key});

  @override
  State<SesiKasScreen> createState() => _SesiKasScreenState();
}

class _SesiKasScreenState extends State<SesiKasScreen> {
  Map<String, dynamic>? _sesiAktif;
  Map<String, double>? _ringkasan;
  final _modalCtrl = TextEditingController(text: '500000');
  final _fisikCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final sesi = await DatabaseHelper.instance.getSesiAktif();
    Map<String, double>? ringkasan;
    if (sesi != null) {
      ringkasan = await DatabaseHelper.instance.getRingkasanKasSesi(
        sesi['id_sesi'] as int,
        (sesi['modal_awal'] as num).toDouble(),
      );
    }
    if (mounted) {
      setState(() {
        _sesiAktif = sesi;
        _ringkasan = ringkasan;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sesiAktif == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Buka Sesi Kas Harian', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Modal standar Rp500.000. Stok akhir bahan baku kemarin otomatis di-carry-over.', style: TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 16),
                TextField(
                  controller: _modalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Modal Awal Kasir (Rp)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      await DatabaseHelper.instance.bukaSesiKas(double.tryParse(_modalCtrl.text) ?? 500000);
                      _refresh();
                    },
                    child: const Text('Buka Sesi & Kunci Carry-Over Stok'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Status Sesi Kas: AKTIF (BUKA)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                const Divider(),
                _rowKas('Modal Awal Laci', _ringkasan?['modal_awal'] ?? 0),
                _rowKas('+ Pemasukan Tunai', _ringkasan?['tunai'] ?? 0),
                _rowKas('- Belanja Bahan & Pengeluaran', _ringkasan?['pengeluaran'] ?? 0),
                const Divider(),
                _rowKas('Saldo Kas Fisik Seharusnya', _ringkasan?['saldo_kas_sistem'] ?? 0, bold: true),
                _rowKas('Omzet Non-Tunai / QRIS (Terpisah)', _ringkasan?['non_tunai'] ?? 0),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Penutupan & Rekonsiliasi Akhir Hari', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextField(
                  controller: _fisikCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Uang Fisik Dihitung di Laci (Rp)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _catatanCtrl,
                  decoration: const InputDecoration(labelText: 'Catatan Selisih (Jika ada)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2C1E16)),
                    onPressed: () async {
                      final fisik = double.tryParse(_fisikCtrl.text) ?? 0;
                      await DatabaseHelper.instance.tutupSesiKas(
                        _sesiAktif!['id_sesi'] as int,
                        fisik,
                        _ringkasan?['saldo_kas_sistem'] ?? 0,
                        _catatanCtrl.text,
                      );
                      _fisikCtrl.clear();
                      _catatanCtrl.clear();
                      _refresh();
                    },
                    child: const Text('Tutup & Kunci Sesi Kas'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _rowKas(String label, double val, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(rupiahFormat.format(val), style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w600)),
        ],
      ),
    );
  }
}

// ==================== 5. MODUL BAHAN BAKU & AUDIT (MANAJERIAL) ====================
class BahanBakuScreen extends StatefulWidget {
  const BahanBakuScreen({super.key});

  @override
  State<BahanBakuScreen> createState() => _BahanBakuScreenState();
}

class _BahanBakuScreenState extends State<BahanBakuScreen> {
  List> _bahan = [];

  @override
  void initState() {
    super.initState();
    _loadBahan();
  }

  Future<void> _loadBahan() async {
    final db = await DatabaseHelper.instance.database;
    final res = await db.query('bahan_baku', orderBy: 'nama_bahan ASC');
    if (mounted) setState(() => _bahan = res);
  }

  void _dialogPenyesuaian(Map<String, dynamic> b) {
    final fisikCtrl = TextEditingController(text: b['stok_akhir'].toString());
    final alasanCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Penyesuaian Stok: ${b['nama_bahan']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Stok Sistem Saat Ini: ${b['stok_akhir']} ${b['satuan']}'),
            const SizedBox(height: 10),
            TextField(controller: fisikCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok Fisik Aktual')),
            const SizedBox(height: 10),
            TextField(controller: alasanCtrl, decoration: const InputDecoration(labelText: 'Alasan Wajib (susut/tumpah/dll)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              if (alasanCtrl.text.trim().isEmpty) return;
              await DatabaseHelper.instance.sesuaikanStokFisik(
                idBahan: b['id_bahan'] as int,
                namaBahan: b['nama_bahan'] as String,
                stokSistem: (b['stok_akhir'] as num).toDouble(),
                stokFisik: double.tryParse(fisikCtrl.text) ?? 0,
                alasan: alasanCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _loadBahan();
            },
            child: const Text('Simpan ke Audit Log'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _bahan.length,
      itemBuilder: (ctx, i) {
        final b = _bahan[i];
        final double akhir = (b['stok_akhir'] as num).toDouble();
        final double min = (b['stok_minimum'] as num).toDouble();
        final bool kritis = akhir <= min;

        return Card(
          color: kritis ? Colors.amber.shade50 : null,
          child: ListTile(
            title: Text('${b['nama_bahan']} (${b['satuan']})', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Awal: ${b['stok_awal']} | +Masuk: ${b['stok_masuk']} | -Keluar: ${b['stok_keluar']} | ±Kor: ${b['penyesuaian']}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$akhir ${b['satuan']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                    Text(kritis ? 'STOK MIN!' : 'Aman', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: kritis ? Colors.red : Colors.green)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.edit_note),
                  tooltip: 'Penyesuaian Stok Fisik',
                  onPressed: () => _dialogPenyesuaian(b),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ==================== 6. MODUL LAPORAN MIS (MANAJERIAL) ====================
class LaporanMisScreen extends StatefulWidget {
  const LaporanMisScreen({super.key});

  @override
  State<LaporanMisScreen> createState() => _LaporanMisScreenState();
}

class _LaporanMisScreenState extends State<LaporanMisScreen> {
  double _omzet = 0;
  int _jumlahTrx = 0;
  List> _auditLogs = [];

  @override
  void initState() {
    super.initState();
    _loadMis();
  }

  Future<void> _loadMis() async {
    final db = await DatabaseHelper.instance.database;
    final kpi = await db.rawQuery('SELECT COUNT(id_transaksi) AS jml, COALESCE(SUM(total_bayar), 0) AS omzet FROM transaksi');
    final audit = await db.query('audit_logs', orderBy: 'id_audit DESC', limit: 20);

    if (mounted) {
      setState(() {
        _jumlahTrx = (kpi.first['jml'] as int?) ?? 0;
        _omzet = (kpi.first['omzet'] as num).toDouble();
        _auditLogs = audit;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Omzet', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(rupiahFormat.format(_omzet), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF4A6B5D))),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Transaksi', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text('$_jumlahTrx Order', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Audit Log Penyesuaian Stok & Persetujuan Pemilik', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        if (_auditLogs.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Belum ada catatan penyesuaian stok.')))
        else
          ..._auditLogs.map((a) => Card(
                child: ListTile(
                  title: Text('${a['nama_bahan']} (Selisih: ${a['selisih']})', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Alasan: ${a['alasan']}\nStatus: ${a['status_persetujuan']}'),
                  trailing: a['status_persetujuan'] != 'Disetujui Pemilik'
                      ? FilledButton(
                          onPressed: () async {
  final db = await DatabaseHelper.instance.database;
  await db.update(
    'audit_logs',
    {'status_persetujuan': 'Disetujui Pemilik'},
    where: 'id_audit = ?',
    whereArgs: [a['id_audit']],
  );
  _loadMis();
},
                          child: const Text('Setujui'),
                        )
                      : const Icon(Icons.verified, color: Colors.green),
                ),
              )),
      ],
    );
  }
}