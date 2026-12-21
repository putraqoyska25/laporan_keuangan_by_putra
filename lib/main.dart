import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Alias tipe Firestore agar pendek & mudah dicek
typedef FsSnapshot = QuerySnapshot<Map<String, dynamic>>;
typedef FsDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const LaporanKeuanganApp());
}

// ======================= TEMA GOLD SARO =======================
const Color kBgDark = Color(0xFF0F141E);
const Color kCardDark = Color(0xFF1A2232);
const Color kGold = Color(0xFFE8C547);
const Color kGreen = Color(0xFF2ECC71);
const Color kRed = Color(0xFFE74C3C);
const Color kBlue = Color(0xFF3498DB);
const Color kOrange = Color(0xFFE67E22);
const Color kTextMuted = Color(0xFF9AA5B1);

String formatRupiah(num value) {
  final f = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  return f.format(value);
}

String formatAngka(num value) {
  final f = NumberFormat.decimalPattern('id_ID');
  return f.format(value);
}

num parseAngka(String text) {
  final clean = text.replaceAll(RegExp(r'[^0-9]'), '');
  return num.tryParse(clean) ?? 0;
}

// ======================= FORMATTER TITIK RIBUAN OTOMATIS =======================
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0));
    }
    final numVal = int.tryParse(digitsOnly) ?? 0;
    final formatted = _formatter.format(numVal);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// ======================= PILIHAN IKON WARNA-WARNI =======================
class AppIconOption {
  final String key;
  final String label;
  final IconData icon;
  final Color color;

  const AppIconOption(this.key, this.label, this.icon, this.color);
}

const List<AppIconOption> kIconOptions = [
  AppIconOption('wallet', 'Tunai', Icons.account_balance_wallet, Color(0xFFE67E22)),
  AppIconOption('bank', 'Rekening', Icons.account_balance, Color(0xFF3498DB)),
  AppIconOption('asset', 'Aset/Modal', Icons.shopping_cart, Color(0xFFF1C40F)),
  AppIconOption('event', 'Event/Donasi', Icons.favorite, Color(0xFFE74C3C)),
  AppIconOption('balance', 'Balance', Icons.savings, Color(0xFF2ECC71)),
  AppIconOption('food', 'Penjualan', Icons.restaurant, Color(0xFFF39C12)),
  AppIconOption('drink', 'Minuman', Icons.local_cafe, Color(0xFF9B59B6)),
  AppIconOption('hpp', 'Bahan Baku', Icons.inventory_2, Color(0xFF1ABC9C)),
  AppIconOption('gas', 'Gas/Listrik', Icons.bolt, Color(0xFFE8C547)),
  AppIconOption('salary', 'Gaji', Icons.badge, Color(0xFF2980B9)),
  AppIconOption('transport', 'Transport', Icons.local_gas_station, Color(0xFFD35400)),
  AppIconOption('rent', 'Sewa', Icons.storefront, Color(0xFF8E44AD)),
  AppIconOption('debt', 'Hutang/Piutang', Icons.receipt_long, Color(0xFF16A085)),
  AppIconOption('transfer', 'Transfer', Icons.swap_horiz, Color(0xFF7F8C8D)),
];

AppIconOption getIconOption(String? key) {
  return kIconOptions.firstWhere(
    (e) => e.key == key,
    orElse: () => kIconOptions.first,
  );
}

// ======================= KATEGORI STANDAR AKUNTANSI (SAK EMKM) =======================
class TxCategory {
  final String name;
  final String type;
  final String iconKey;
  const TxCategory(this.name, this.type, this.iconKey);
}

const List<TxCategory> kCategories = [
  TxCategory('Penjualan Ayam & Menu', 'income', 'food'),
  TxCategory('Penjualan Minuman', 'income', 'drink'),
  TxCategory('Pendapatan Usaha Lain', 'income', 'balance'),
  TxCategory('Bahan Baku (Ayam/Bumbu/Beras)', 'hpp', 'hpp'),
  TxCategory('Gas LPG & Minyak Goreng', 'hpp', 'gas'),
  TxCategory('Kemasan & Plastik', 'hpp', 'asset'),
  TxCategory('Gaji Karyawan', 'expense', 'salary'),
  TxCategory('Listrik, Air & Internet', 'expense', 'gas'),
  TxCategory('Bensin, Ojek & Parkir', 'expense', 'transport'),
  TxCategory('Sewa Tempat', 'expense', 'rent'),
  TxCategory('Perawatan Alat', 'expense', 'asset'),
  TxCategory('Penyusutan Aset Bulanan', 'expense', 'asset'),
  TxCategory('Pembelian Aset Tetap (Kompor/Freezer)', 'asset_buy', 'asset'),
  TxCategory('Modal Disetor / Saldo Awal', 'equity_in', 'bank'),
  TxCategory('Prive / Tarik Pribadi Owner', 'equity_out', 'wallet'),
  TxCategory('Hutang / Talangan Belanja', 'hutang', 'debt'),
  TxCategory('Piutang Pelanggan', 'piutang', 'debt'),
  TxCategory('Transfer Antar Dompet', 'transfer', 'transfer'),
];

String typeLabel(String type) {
  switch (type) {
    case 'income':
      return 'Pemasukan (Omzet)';
    case 'hpp':
      return 'HPP / Bahan Baku';
    case 'expense':
      return 'Beban Operasional';
    case 'asset_buy':
      return 'Beli Aset Tetap';
    case 'equity_in':
      return 'Modal Disetor (Ekuitas)';
    case 'equity_out':
      return 'Prive Owner';
    case 'hutang':
      return 'Hutang (Kewajiban)';
    case 'piutang':
      return 'Piutang (Hak Tagih)';
    case 'transfer':
      return 'Transfer Antar Dompet';
    default:
      return type;
  }
}

Color typeColor(String type) {
  switch (type) {
    case 'income':
      return kGreen;
    case 'hpp':
    case 'expense':
      return kRed;
    case 'asset_buy':
    case 'equity_in':
    case 'equity_out':
      return kGold;
    case 'hutang':
      return kOrange;
    case 'piutang':
      return kBlue;
    default:
      return kTextMuted;
  }
}

// ======================= HELPER SINKRONISASI SALDO DOMPET =======================
num walletDeltaForType(String type, num amount) {
  switch (type) {
    case 'income':
    case 'equity_in':
    case 'hutang':
      return amount;
    case 'hpp':
    case 'expense':
    case 'asset_buy':
    case 'equity_out':
    case 'piutang':
    case 'transfer':
      return -amount;
    default:
      return 0;
  }
}

Future<void> applyWalletBalanceChange({
  required String walletId,
  required String toWalletId,
  required String type,
  required num amount,
  bool reverse = false,
}) async {
  if (walletId.isEmpty) return;
  final sign = reverse ? -1 : 1;
  final delta = walletDeltaForType(type, amount) * sign;
  final walletsCol = FirebaseFirestore.instance.collection('wallets');

  try {
    if (delta != 0) {
      await walletsCol.doc(walletId).update({'balance': FieldValue.increment(delta)});
    }
    if (type == 'transfer' && toWalletId.isNotEmpty) {
      await walletsCol.doc(toWalletId).update({'balance': FieldValue.increment(amount * sign)});
    }
  } catch (_) {}
}

// ======================= DIALOG KONFIRMASI UNIVERSAL =======================
Future<bool> showActionConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Ya, Lanjutkan',
  Color confirmColor = kGold,
  IconData icon = Icons.help_outline,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: kCardDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(icon, color: confirmColor),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 17))),
        ],
      ),
      content: Text(message, style: const TextStyle(color: Colors.white70, height: 1.4)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal', style: TextStyle(color: kTextMuted)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: confirmColor == kGold ? Colors.black : Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmText, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
  return result == true;
}

Future<bool> showDeleteConfirmDialog(BuildContext context, String title, String detail) {
  return showActionConfirmDialog(
    context,
    title: title,
    message: 'Yakin ingin menghapus "$detail"?\nTindakan ini tidak dapat dibatalkan.',
    confirmText: 'Hapus',
    confirmColor: kRed,
    icon: Icons.warning_amber_rounded,
  );
}

// ======================= LOG AKTIVITAS (NOTIFIKASI) =======================
Future<void> recordActivityLog({
  required String storeId,
  required String action,
  required String message,
  required String actorName,
}) async {
  try {
    await FirebaseFirestore.instance.collection('activity_logs').add({
      'storeId': storeId,
      'action': action,
      'message': message,
      'actorName': actorName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } catch (_) {}
}

// ======================= ROOT APP =======================
class LaporanKeuanganApp extends StatelessWidget {
  const LaporanKeuanganApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Laporan Keuangan by Putra',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: kBgDark,
        colorScheme: const ColorScheme.dark(primary: kGold, secondary: kGold, surface: kCardDark),
        appBarTheme: const AppBarTheme(
          backgroundColor: kCardDark,
          foregroundColor: kGold,
          elevation: 0,
        ),
        cardColor: kCardDark,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: kGold)));
        }
        if (snapshot.data == null) {
          return const LoginPage();
        }
        return MainShell(user: snapshot.data!);
      },
    );
  }
}

// ======================= HALAMAN LOGIN (MULTI-OWNER & PILIHAN PERAN) =======================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nameCtrl = TextEditingController();
  final _storeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String _selectedRole = 'owner'; // 'owner', 'kepala_toko', 'karyawan'
  bool _isRegisterMode = false;
  bool _obscure = true;
  bool _loading = false;

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();

    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan password wajib diisi.')),
      );
      return;
    }

    if (_isRegisterMode && _selectedRole == 'owner') {
      final name = _nameCtrl.text.trim();
      final storeName = _storeCtrl.text.trim();
      if (name.isEmpty || storeName.isEmpty || pass.length < 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Isi nama lengkap, nama usaha, dan password minimal 6 karakter.')),
        );
        return;
      }

      final ok = await showActionConfirmDialog(
        context,
        title: 'Konfirmasi Daftar Usaha Baru',
        message: 'Daftarkan "$storeName" atas nama Owner "$name" dengan email "$email"?',
        confirmText: 'Daftar Sekarang',
      );
      if (!ok) return;

      setState(() => _loading = true);
      try {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: pass);
        final uid = cred.user!.uid;
        final storeId = 'store_$uid';
        final db = FirebaseFirestore.instance;
        final batch = db.batch();

        batch.set(db.collection('stores').doc(storeId), {
          'name': storeName,
          'ownerUid': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        batch.set(db.collection('users').doc(uid), {
          'name': name,
          'email': email,
          'role': 'owner',
          'storeId': storeId,
          'storeName': storeName,
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
        });

        await batch.commit();
      } on FirebaseAuthException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message ?? 'Pendaftaran gagal'), backgroundColor: kRed),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menyimpan profil: $e'), backgroundColor: kRed),
          );
        }
      } finally {
        if (mounted) setState(() => _loading = false);
      }
      return;
    }

    // Mode Masuk (Login)
    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      final doc = await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).get();

      if (!doc.exists || doc.data() == null) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Akun Anda belum terdaftar atau akses telah dihapus oleh Owner.'),
              backgroundColor: kRed,
            ),
          );
        }
        return;
      }

      final data = doc.data()!;
      final status = (data['status'] ?? 'active').toString();
      final actualRole = (data['role'] ?? 'karyawan').toString();

      if (status == 'pending') {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Akun Anda sedang menunggu persetujuan akses dari Owner.'),
              backgroundColor: kOrange,
            ),
          );
        }
        return;
      }

      if (status == 'revoked') {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Akses akun Anda telah dinonaktifkan oleh Owner.'),
              backgroundColor: kRed,
            ),
          );
        }
        return;
      }

      if (actualRole != _selectedRole) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Peran tidak cocok. Akun ini terdaftar sebagai ${actualRole.toUpperCase()}.'),
              backgroundColor: kRed,
            ),
          );
        }
        return;
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Login gagal'), backgroundColor: kRed),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ketik email Anda dulu di kolom Email, lalu tekan Lupa Password.')),
      );
      return;
    }
    final ok = await showActionConfirmDialog(
      context,
      title: 'Kirim Reset Password?',
      message: 'Link untuk mereset kata sandi akan dikirim ke:\n$email',
      confirmText: 'Kirim Link',
    );
    if (!ok) return;

    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Link reset password telah dikirim ke $email'), backgroundColor: kGreen),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Gagal mengirim email reset'), backgroundColor: kRed),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwnerSelected = _selectedRole == 'owner';

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            color: kCardDark,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.account_balance_wallet, size: 52, color: kGold),
                  const SizedBox(height: 10),
                  const Text('Laporan Keuangan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kGold)),
                  const Text('by Putra • Standar SAK EMKM', style: TextStyle(color: kTextMuted, fontSize: 12)),
                  const SizedBox(height: 18),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Masuk / Daftar Sebagai:', style: TextStyle(color: kTextMuted, fontSize: 12)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _roleChip('owner', 'Owner'),
                      const SizedBox(width: 6),
                      _roleChip('kepala_toko', 'Kepala Toko'),
                      const SizedBox(width: 6),
                      _roleChip('karyawan', 'Karyawan'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!isOwnerSelected)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: kBgDark,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: kBlue.withOpacity(0.5)),
                      ),
                      child: const Text(
                        'Akun Kepala Toko & Karyawan didaftarkan oleh Owner usaha Anda. Gunakan email & password yang diberikan Owner.',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (_isRegisterMode && isOwnerSelected) ...[
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap Owner',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _storeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Usaha / Toko (mis: GOLD SARO)',
                        prefixIcon: Icon(Icons.storefront_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: kGold),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  if (!_isRegisterMode)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _loading ? null : _forgotPassword,
                        child: const Text('Lupa Password?', style: TextStyle(color: kGold, fontSize: 13)),
                      ),
                    )
                  else
                    const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                          : Text(
                              _isRegisterMode && isOwnerSelected ? 'Daftar Usaha Baru' : 'Masuk',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                    ),
                  ),
                  if (isOwnerSelected) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _loading ? null : () => setState(() => _isRegisterMode = !_isRegisterMode),
                      child: Text(
                        _isRegisterMode ? 'Sudah punya akun Owner? Masuk di sini' : 'Owner baru? Daftar Usaha Baru',
                        style: const TextStyle(color: kGold, fontSize: 13),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleChip(String value, String label) {
    final selected = _selectedRole == value;
    return Expanded(
      child: ChoiceChip(
        label: Center(
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: selected ? Colors.black : Colors.white)),
        ),
        selected: selected,
        selectedColor: kGold,
        backgroundColor: kBgDark,
        onSelected: (_) {
          setState(() {
            _selectedRole = value;
            if (value != 'owner') _isRegisterMode = false;
          });
        },
      ),
    );
  }
}

// ======================= MAIN SHELL =======================
class MainShell extends StatefulWidget {
  final User user;
  const MainShell({super.key, required this.user});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  String _role = 'karyawan';
  String _userName = 'Pengguna';
  String _storeId = '';
  String _storeName = 'GOLD SARO';
  bool _profileLoaded = false;
  StreamSubscription? _logSub;
  DateTime _appStartTime = DateTime.now();

  bool _notifIn = true;
  bool _notifOut = true;
  bool _notifCreate = true;
  bool _notifUpdate = true;
  bool _notifDelete = true;
  String _customToneName = 'Nada Bawaan HP';

  @override
  void initState() {
    super.initState();
    _appStartTime = DateTime.now();
    _loadProfileAndPrefs();
  }

  Future<void> _loadProfileAndPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _notifIn = prefs.getBool('notif_in') ?? true;
    _notifOut = prefs.getBool('notif_out') ?? true;
    _notifCreate = prefs.getBool('notif_create') ?? true;
    _notifUpdate = prefs.getBool('notif_update') ?? true;
    _notifDelete = prefs.getBool('notif_delete') ?? true;
    _customToneName = prefs.getString('custom_tone_name') ?? 'Nada Bawaan HP';

    try {
      DocumentSnapshot<Map<String, dynamic>>? doc;
      for (int i = 0; i < 5; i++) {
        final res = await FirebaseFirestore.instance.collection('users').doc(widget.user.uid).get();
        if (res.exists && res.data() != null) {
          doc = res;
          break;
        }
        await Future.delayed(const Duration(milliseconds: 800));
      }

      if (doc != null && doc.exists && doc.data() != null) {
        final d = doc.data()!;
        final status = (d['status'] ?? 'active').toString();
        if (status != 'active') {
          await FirebaseAuth.instance.signOut();
          return;
        }
        _role = (d['role'] ?? 'karyawan').toString().toLowerCase();
        _userName = (d['name'] ?? widget.user.email ?? 'Pengguna').toString();
        _storeId = (d['storeId'] ?? 'store_${widget.user.uid}').toString();
        _storeName = (d['storeName'] ?? 'Usaha Saya').toString();
      } else {
        await FirebaseAuth.instance.signOut();
        return;
      }
    } catch (_) {
      _userName = widget.user.email ?? 'Pengguna';
      _storeId = 'store_${widget.user.uid}';
    }

    if (mounted) {
      setState(() => _profileLoaded = true);
    }
    _listenRealtimeLogs();
  }

  void _listenRealtimeLogs() {
    _logSub?.cancel();
    if (_storeId.isEmpty) return;
    _logSub = FirebaseFirestore.instance
        .collection('activity_logs')
        .where('storeId', isEqualTo: _storeId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .listen((snap) {
      if (snap.docs.isEmpty || !mounted) return;
      final data = snap.docs.first.data();
      final ts = data['createdAt'] as Timestamp?;
      if (ts == null || ts.toDate().isBefore(_appStartTime)) return;
      final action = (data['action'] ?? '').toString();
      bool allow = false;
      if (action == 'in' && _notifIn) allow = true;
      if (action == 'out' && _notifOut) allow = true;
      if (action == 'create' && _notifCreate) allow = true;
      if (action == 'update' && _notifUpdate) allow = true;
      if (action == 'delete' && _notifDelete) allow = true;
      if (allow) {
        SystemSound.play(SystemSoundType.alert);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: kCardDark,
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                const Icon(Icons.notifications_active, color: kGold),
                const SizedBox(width: 8),
                Expanded(child: Text('${data['message']} (oleh ${data['actorName']})', style: const TextStyle(color: Colors.white))),
              ],
            ),
          ),
        );
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _logSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_profileLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: kGold)));
    }

    final pages = [
      DashboardPage(user: widget.user, userName: _userName, role: _role, storeId: _storeId, storeName: _storeName),
      WalletsPage(user: widget.user, userName: _userName, role: _role, storeId: _storeId),
      ReportPage(user: widget.user, userName: _userName, role: _role, storeId: _storeId),
      SettingsPage(
        user: widget.user,
        userName: _userName,
        role: _role,
        storeId: _storeId,
        storeName: _storeName,
        notifIn: _notifIn,
        notifOut: _notifOut,
        notifCreate: _notifCreate,
        notifUpdate: _notifUpdate,
        notifDelete: _notifDelete,
        customToneName: _customToneName,
        onPrefsChanged: (inV, outV, crV, upV, delV, tone) {
          setState(() {
            _notifIn = inV;
            _notifOut = outV;
            _notifCreate = crV;
            _notifUpdate = upV;
            _notifDelete = delV;
            _customToneName = tone;
          });
        },
      ),
    ];

    return Scaffold(
      body: pages[_tabIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        backgroundColor: kCardDark,
        selectedItemColor: kGold,
        unselectedItemColor: kTextMuted,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Dompet'),
          BottomNavigationBarItem(icon: Icon(Icons.pie_chart), label: 'Laporan'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Pengaturan'),
        ],
      ),
    );
  }
}

// ======================= 1. HALAMAN BERANDA =======================
class DashboardPage extends StatelessWidget {
  final User user;
  final String userName;
  final String role;
  final String storeId;
  final String storeName;
  const DashboardPage({
    super.key,
    required this.user,
    required this.userName,
    required this.role,
    required this.storeId,
    required this.storeName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(storeName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text('$userName • ${role.toUpperCase()}', style: const TextStyle(fontSize: 12, color: kTextMuted)),
          ],
        ),
        actions: [
          if (role == 'owner')
            IconButton(
              icon: const Icon(Icons.group_add),
              tooltip: 'Kelola Tim',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => TeamManagementPage(storeId: storeId, storeName: storeName, actorName: userName)),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: () async {
              final ok = await showActionConfirmDialog(
                context,
                title: 'Keluar Akun?',
                message: 'Yakin ingin keluar dari akun $userName?',
                confirmText: 'Keluar',
                confirmColor: kRed,
                icon: Icons.logout,
              );
              if (ok) await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kGold,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('Transaksi', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AddEditTransactionPage(storeId: storeId, userName: userName, role: role)),
        ),
      ),
      body: StreamBuilder<FsSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .where('storeId', isEqualTo: storeId)
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat data: ${snap.error}\nPastikan aturan firestore.rules sudah dipublish.',
                  style: const TextStyle(color: kRed),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: kGold));
          }

          final docs = snap.data?.docs ?? [];
          num omzet = 0, hpp = 0, beban = 0, modal = 0, prive = 0, asetBeli = 0;

          for (final doc in docs) {
            final d = doc.data();
            final amt = (d['amount'] ?? 0) as num;
            switch (d['type']) {
              case 'income':
                omzet += amt;
                break;
              case 'hpp':
                hpp += amt;
                break;
              case 'expense':
                beban += amt;
                break;
              case 'asset_buy':
                asetBeli += amt;
                break;
              case 'equity_in':
                modal += amt;
                break;
              case 'equity_out':
                prive += amt;
                break;
            }
          }

          final labaBersih = omzet - hpp - beban;
          final saldoKas = labaBersih + modal - prive - asetBeli;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kCardDark,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kGold.withOpacity(0.4)),
                ),
                child: Column(
                  children: [
                    const Text('SALDO BERSIH KAS', style: TextStyle(color: kTextMuted, fontSize: 12, letterSpacing: 1)),
                    const SizedBox(height: 6),
                    Text(formatRupiah(saldoKas), style: const TextStyle(color: kGold, fontSize: 28, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text('Laba/Rugi Bersih Usaha: ${formatRupiah(labaBersih)}', style: TextStyle(color: labaBersih >= 0 ? kGreen : kRed, fontSize: 13)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _miniStat('Omzet Jualan', omzet, kGreen, Icons.arrow_downward)),
                        const SizedBox(width: 10),
                        Expanded(child: _miniStat('HPP + Beban', hpp + beban, kRed, Icons.arrow_upward)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Riwayat Transaksi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              if (docs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: kCardDark, borderRadius: BorderRadius.circular(14)),
                  child: const Column(
                    children: [
                      Text('Belum ada transaksi.', style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      Text(
                        'Tekan tombol "+ Transaksi" di bawah atau buat Dompet baru dengan Saldo Awal (otomatis tercatat sebagai Modal Disetor).',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: kTextMuted, fontSize: 13),
                      ),
                    ],
                  ),
                )
              else
                ...docs.map((doc) {
                  final d = doc.data();
                  final opt = getIconOption(d['iconKey']);
                  final type = (d['type'] ?? 'expense').toString();
                  final title = (d['category'] ?? 'Transaksi').toString();
                  final note = (d['note'] ?? '').toString();
                  final amount = (d['amount'] ?? 0) as num;
                  final walletName = (d['walletName'] ?? '').toString();
                  final toWalletName = (d['toWalletName'] ?? '').toString();
                  final createdByName = (d['createdByName'] ?? '').toString();
                  final isDebt = type == 'hutang' || type == 'piutang';
                  final status = (d['debtStatus'] ?? 'Belum Lunas').toString();

                  final walletInfo = type == 'transfer' && toWalletName.isNotEmpty
                      ? '$walletName → $toWalletName'
                      : walletName;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: opt.color.withOpacity(0.2),
                        child: Icon(opt.icon, color: opt.color),
                      ),
                      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${typeLabel(type)}${walletInfo.isNotEmpty ? ' • $walletInfo' : ''}${note.isNotEmpty ? '\n$note' : ''}\nOleh: $createdByName',
                            style: const TextStyle(color: kTextMuted, fontSize: 12),
                          ),
                          if (isDebt)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: InkWell(
                                onTap: () async {
                                  final next = status == 'Lunas' ? 'Belum Lunas' : 'Lunas';
                                  final ok = await showActionConfirmDialog(
                                    context,
                                    title: 'Ubah Status?',
                                    message: 'Ubah status "$title" (${formatRupiah(amount)}) dari $status menjadi $next?',
                                    confirmText: 'Ubah Status',
                                  );
                                  if (!ok) return;
                                  await FirebaseFirestore.instance.collection('transactions').doc(doc.id).update({'debtStatus': next});
                                  await recordActivityLog(
                                    storeId: storeId,
                                    action: 'update',
                                    message: 'Status $title diubah jadi $next',
                                    actorName: userName,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: status == 'Lunas' ? kGreen.withOpacity(0.2) : kOrange.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: status == 'Lunas' ? kGreen : kOrange),
                                  ),
                                  child: Text(
                                    'Status: $status (ketuk untuk ubah)',
                                    style: TextStyle(fontSize: 11, color: status == 'Lunas' ? kGreen : kOrange, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${type == 'income' || type == 'equity_in' || type == 'hutang' ? '+' : type == 'transfer' ? '⇄' : '-'}${formatRupiah(amount)}',
                            style: TextStyle(color: typeColor(type), fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                child: const Icon(Icons.edit, size: 18, color: kGold),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AddEditTransactionPage(
                                      storeId: storeId,
                                      docId: doc.id,
                                      existingData: d,
                                      userName: userName,
                                      role: role,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              InkWell(
                                child: const Icon(Icons.delete_outline, size: 18, color: kRed),
                                onTap: () async {
                                  if (role == 'karyawan') {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Hanya Owner / Kepala Toko yang bisa menghapus transaksi.')),
                                    );
                                    return;
                                  }
                                  final ok = await showDeleteConfirmDialog(
                                    context,
                                    'Hapus Transaksi',
                                    '$title - ${formatRupiah(amount)}',
                                  );
                                  if (!ok) return;
                                  await applyWalletBalanceChange(
                                    walletId: (d['walletId'] ?? '').toString(),
                                    toWalletId: (d['toWalletId'] ?? '').toString(),
                                    type: type,
                                    amount: amount,
                                    reverse: true,
                                  );
                                  await FirebaseFirestore.instance.collection('transactions').doc(doc.id).delete();
                                  await recordActivityLog(
                                    storeId: storeId,
                                    action: 'delete',
                                    message: 'Menghapus transaksi $title (${formatRupiah(amount)})',
                                    actorName: userName,
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Widget _miniStat(String label, num value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kBgDark, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(color: kTextMuted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          Text(formatRupiah(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
        ],
      ),
    );
  }
}

// ======================= 2. HALAMAN DOMPET / POS KAS =======================
class WalletsPage extends StatelessWidget {
  final User user;
  final String userName;
  final String role;
  final String storeId;
  const WalletsPage({super.key, required this.user, required this.userName, required this.role, required this.storeId});

  Future<void> _seedExampleWallets(BuildContext context) async {
    final ok = await showActionConfirmDialog(
      context,
      title: 'Buat Dompet Bawaan?',
      message: 'Akan membuat 5 contoh dompet bawaan (Tabungan Rekening, Tunai Kasir, Alat & Modal, Event & Donasi, Balance).',
      confirmText: 'Buat Sekarang',
    );
    if (!ok) return;

    final col = FirebaseFirestore.instance.collection('wallets');
    final examples = [
      {'storeId': storeId, 'name': 'Tabungan Rekening', 'balance': 0, 'includeInTotal': true, 'iconKey': 'bank', 'notify': true},
      {'storeId': storeId, 'name': 'Tunai (Kasir)', 'balance': 0, 'includeInTotal': true, 'iconKey': 'wallet', 'notify': true},
      {'storeId': storeId, 'name': 'Alat & Modal', 'balance': 0, 'includeInTotal': false, 'iconKey': 'asset', 'notify': false},
      {'storeId': storeId, 'name': 'Dompet Event & Donasi', 'balance': 0, 'includeInTotal': false, 'iconKey': 'event', 'notify': false},
      {'storeId': storeId, 'name': 'Dompet Balance', 'balance': 0, 'includeInTotal': false, 'iconKey': 'balance', 'notify': false},
    ];
    for (final e in examples) {
      await col.add(e);
    }
    await recordActivityLog(storeId: storeId, action: 'create', message: 'Memuat contoh dompet bawaan', actorName: userName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dompet Saya'),
        actions: [
          if (role == 'owner' || role == 'kepala_toko')
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Tambah Dompet',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AddEditWalletPage(storeId: storeId, userName: userName)),
              ),
            ),
        ],
      ),
      body: StreamBuilder<FsSnapshot>(
        stream: FirebaseFirestore.instance.collection('wallets').where('storeId', isEqualTo: storeId).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}', style: const TextStyle(color: kRed)));
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: kGold));
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 56, color: kGold),
                    const SizedBox(height: 12),
                    const Text('Belum ada Dompet / Pos Kas', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                      'Tekan tombol di bawah untuk membuat contoh dompet bawaan atau tekan ikon + di pojok kanan atas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kTextMuted),
                    ),
                    const SizedBox(height: 16),
                    if (role == 'owner' || role == 'kepala_toko')
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
                        icon: const Icon(Icons.auto_fix_high),
                        label: const Text('Isi Contoh Dompet Bawaan'),
                        onPressed: () => _seedExampleWallets(context),
                      ),
                  ],
                ),
              ),
            );
          }

          final included = docs.where((e) => (e.data()['includeInTotal'] ?? true) == true).toList();
          final excluded = docs.where((e) => (e.data()['includeInTotal'] ?? true) == false).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Masukkan dalam Total', style: TextStyle(color: kTextMuted, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...included.map((doc) => _walletTile(context, doc)),
              const SizedBox(height: 20),
              const Text('Kecualikan dari Total', style: TextStyle(color: kTextMuted, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...excluded.map((doc) => _walletTile(context, doc)),
            ],
          );
        },
      ),
    );
  }

  Widget _walletTile(BuildContext context, FsDoc doc) {
    final d = doc.data();
    final opt = getIconOption(d['iconKey']);
    final name = (d['name'] ?? 'Dompet').toString();
    final balance = (d['balance'] ?? 0) as num;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: opt.color.withOpacity(0.2),
          child: Icon(opt.icon, color: opt.color),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(formatRupiah(balance), style: const TextStyle(color: kGold)),
        trailing: (role == 'owner' || role == 'kepala_toko')
            ? PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddEditWalletPage(storeId: storeId, docId: doc.id, existingData: d, userName: userName),
                      ),
                    );
                  } else if (v == 'delete') {
                    if (role != 'owner') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Hanya Owner yang dapat menghapus dompet.')),
                      );
                      return;
                    }
                    final ok = await showDeleteConfirmDialog(context, 'Hapus Dompet', name);
                    if (!ok) return;
                    await FirebaseFirestore.instance.collection('wallets').doc(doc.id).delete();
                    await recordActivityLog(storeId: storeId, action: 'delete', message: 'Menghapus dompet $name', actorName: userName);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit Dompet')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus Dompet', style: TextStyle(color: kRed))),
                ],
              )
            : null,
      ),
    );
  }
}

class AddEditWalletPage extends StatefulWidget {
  final String storeId;
  final String? docId;
  final Map<String, dynamic>? existingData;
  final String userName;
  const AddEditWalletPage({super.key, required this.storeId, this.docId, this.existingData, required this.userName});

  @override
  State<AddEditWalletPage> createState() => _AddEditWalletPageState();
}

class _AddEditWalletPageState extends State<AddEditWalletPage> {
  final _nameCtrl = TextEditingController();
  final _balCtrl = TextEditingController();
  bool _includeInTotal = true;
  bool _notify = true;
  String _iconKey = 'wallet';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final d = widget.existingData!;
      _nameCtrl.text = (d['name'] ?? '').toString();
      final initBal = (d['balance'] ?? 0) as num;
      _balCtrl.text = formatAngka(initBal);
      _includeInTotal = (d['includeInTotal'] ?? true) == true;
      _notify = (d['notify'] ?? true) == true;
      _iconKey = (d['iconKey'] ?? 'wallet').toString();
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama dompet wajib diisi.')));
      return;
    }
    final bal = parseAngka(_balCtrl.text);
    final isNew = widget.docId == null;

    final ok = await showActionConfirmDialog(
      context,
      title: isNew ? 'Konfirmasi Tambah Dompet' : 'Konfirmasi Ubah Dompet',
      message: isNew
          ? 'Buat dompet "$name" dengan saldo awal ${formatRupiah(bal)}?\n${bal > 0 ? 'Saldo awal akan otomatis tercatat sebagai Modal Disetor (Ekuitas) di daftar Transaksi.' : ''}'
          : 'Simpan perubahan pada dompet "$name" (Saldo: ${formatRupiah(bal)})?',
      confirmText: isNew ? 'Simpan Dompet' : 'Simpan Perubahan',
    );
    if (!ok) return;

    setState(() => _saving = true);
    final payload = {
      'storeId': widget.storeId,
      'name': name,
      'balance': bal,
      'includeInTotal': _includeInTotal,
      'notify': _notify,
      'iconKey': _iconKey,
    };
    final col = FirebaseFirestore.instance.collection('wallets');
    if (isNew) {
      final docRef = await col.add(payload);
      // Otomatis catat Saldo Awal > 0 sebagai Modal Disetor (Ekuitas) sesuai SAK EMKM
      if (bal > 0) {
        await FirebaseFirestore.instance.collection('transactions').add({
          'storeId': widget.storeId,
          'category': 'Modal Disetor / Saldo Awal',
          'type': 'equity_in',
          'iconKey': 'bank',
          'amount': bal,
          'note': 'Saldo awal dompet $name',
          'walletId': docRef.id,
          'walletName': name,
          'toWalletId': '',
          'toWalletName': '',
          'debtStatus': '',
          'createdBy': FirebaseAuth.instance.currentUser?.uid ?? '',
          'createdByName': widget.userName,
          'date': FieldValue.serverTimestamp(),
        });
      }
      await recordActivityLog(storeId: widget.storeId, action: 'create', message: 'Menambah dompet baru: $name', actorName: widget.userName);
    } else {
      await col.doc(widget.docId).update(payload);
      await recordActivityLog(storeId: widget.storeId, action: 'update', message: 'Mengubah dompet: $name', actorName: widget.userName);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.docId == null ? 'Tambah Dompet' : 'Edit Dompet')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Nama Dompet / Pos Kas', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _balCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Saldo Awal (Rp)',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            title: const Text('Masukkan dalam Total Kas'),
            subtitle: const Text('Matikan untuk pos Aset & Modal / Non-Operasional'),
            value: _includeInTotal,
            activeColor: kGold,
            onChanged: (v) => setState(() => _includeInTotal = v),
          ),
          SwitchListTile(
            title: const Text('Aktifkan Pemberitahuan'),
            value: _notify,
            activeColor: kGold,
            onChanged: (v) => setState(() => _notify = v),
          ),
          const SizedBox(height: 12),
          const Text('Pilih Ikon Warna-Warni:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: kIconOptions.map((opt) {
              final selected = opt.key == _iconKey;
              return GestureDetector(
                onTap: () => setState(() => _iconKey = opt.key),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: selected ? opt.color : opt.color.withOpacity(0.2),
                      child: Icon(opt.icon, color: selected ? Colors.white : opt.color),
                    ),
                    const SizedBox(height: 4),
                    Text(opt.label, style: TextStyle(fontSize: 10, color: selected ? kGold : kTextMuted)),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
              onPressed: _saving ? null : _save,
              child: const Text('Simpan Dompet', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= FORM TAMBAH / EDIT TRANSAKSI =======================
class AddEditTransactionPage extends StatefulWidget {
  final String storeId;
  final String? docId;
  final Map<String, dynamic>? existingData;
  final String userName;
  final String role;
  const AddEditTransactionPage({
    super.key,
    required this.storeId,
    this.docId,
    this.existingData,
    required this.userName,
    required this.role,
  });

  @override
  State<AddEditTransactionPage> createState() => _AddEditTransactionPageState();
}

class _AddEditTransactionPageState extends State<AddEditTransactionPage> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  TxCategory _selectedCategory = kCategories.first;
  String _selectedIconKey = kCategories.first.iconKey;
  String _walletId = '';
  String _walletName = 'Tunai (Kasir)';
  String _toWalletId = '';
  String _toWalletName = '';
  String _debtStatus = 'Belum Lunas';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final d = widget.existingData!;
      final initAmt = (d['amount'] ?? 0) as num;
      _amountCtrl.text = initAmt > 0 ? formatAngka(initAmt) : '';
      _noteCtrl.text = (d['note'] ?? '').toString();
      _selectedIconKey = (d['iconKey'] ?? 'food').toString();
      _walletId = (d['walletId'] ?? '').toString();
      _walletName = (d['walletName'] ?? 'Tunai (Kasir)').toString();
      _toWalletId = (d['toWalletId'] ?? '').toString();
      _toWalletName = (d['toWalletName'] ?? '').toString();
      _debtStatus = (d['debtStatus'] ?? 'Belum Lunas').toString();
      final catName = (d['category'] ?? '').toString();
      _selectedCategory = kCategories.firstWhere((c) => c.name == catName, orElse: () => kCategories.first);
    }
  }

  Future<void> _save() async {
    final amt = parseAngka(_amountCtrl.text);
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Masukkan nominal yang valid.')));
      return;
    }
    if (_selectedCategory.type == 'transfer' && (_toWalletId.isEmpty || _toWalletId == _walletId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Untuk Transfer, pilih Dompet Tujuan yang berbeda dari Dompet Asal.')),
      );
      return;
    }

    final isNew = widget.docId == null;
    final ok = await showActionConfirmDialog(
      context,
      title: isNew ? 'Konfirmasi Simpan Transaksi' : 'Konfirmasi Ubah Transaksi',
      message: '${_selectedCategory.name}\nNominal: ${formatRupiah(amt)}\nDompet: $_walletName\n\nPastikan nominal sudah benar sebelum menyimpan.',
      confirmText: isNew ? 'Simpan' : 'Simpan Perubahan',
    );
    if (!ok) return;

    setState(() => _saving = true);
    final payload = {
      'storeId': widget.storeId,
      'category': _selectedCategory.name,
      'type': _selectedCategory.type,
      'iconKey': _selectedIconKey,
      'amount': amt,
      'note': _noteCtrl.text.trim(),
      'walletId': _walletId,
      'walletName': _walletName,
      'toWalletId': _selectedCategory.type == 'transfer' ? _toWalletId : '',
      'toWalletName': _selectedCategory.type == 'transfer' ? _toWalletName : '',
      'debtStatus': (_selectedCategory.type == 'hutang' || _selectedCategory.type == 'piutang') ? _debtStatus : '',
      'createdBy': FirebaseAuth.instance.currentUser?.uid ?? '',
      'createdByName': widget.userName,
      'date': widget.existingData?['date'] ?? FieldValue.serverTimestamp(),
    };

    final col = FirebaseFirestore.instance.collection('transactions');
    if (isNew) {
      await col.add(payload);
      await applyWalletBalanceChange(
        walletId: _walletId,
        toWalletId: _toWalletId,
        type: _selectedCategory.type,
        amount: amt,
      );
      final act = (_selectedCategory.type == 'income' || _selectedCategory.type == 'equity_in' || _selectedCategory.type == 'hutang')
          ? 'in'
          : 'out';
      await recordActivityLog(
        storeId: widget.storeId,
        action: act,
        message: '${_selectedCategory.name}: ${formatRupiah(amt)}',
        actorName: widget.userName,
      );
    } else {
      final old = widget.existingData!;
      await applyWalletBalanceChange(
        walletId: (old['walletId'] ?? '').toString(),
        toWalletId: (old['toWalletId'] ?? '').toString(),
        type: (old['type'] ?? '').toString(),
        amount: (old['amount'] ?? 0) as num,
        reverse: true,
      );
      await col.doc(widget.docId).update(payload);
      await applyWalletBalanceChange(
        walletId: _walletId,
        toWalletId: _toWalletId,
        type: _selectedCategory.type,
        amount: amt,
      );
      await recordActivityLog(
        storeId: widget.storeId,
        action: 'update',
        message: 'Edit transaksi ${_selectedCategory.name}: ${formatRupiah(amt)}',
        actorName: widget.userName,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isTransfer = _selectedCategory.type == 'transfer';
    final isDebt = _selectedCategory.type == 'hutang' || _selectedCategory.type == 'piutang';

    return Scaffold(
      appBar: AppBar(title: Text(widget.docId == null ? 'Catat Transaksi' : 'Edit Transaksi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<TxCategory>(
            value: _selectedCategory,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kategori (Standar Akuntansi SAK EMKM)', border: OutlineInputBorder()),
            items: kCategories
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text('${c.name}  [${typeLabel(c.type)}]', overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _selectedCategory = v;
                  _selectedIconKey = v.iconKey;
                });
              }
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Nominal (Rp)',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          StreamBuilder<FsSnapshot>(
            stream: FirebaseFirestore.instance.collection('wallets').where('storeId', isEqualTo: widget.storeId).snapshots(),
            builder: (context, snap) {
              final wallets = snap.data?.docs ?? [];
              if (wallets.isEmpty) {
                return TextFormField(
                  initialValue: _walletName,
                  decoration: const InputDecoration(labelText: 'Dompet / Pos Kas', border: OutlineInputBorder()),
                  onChanged: (v) => _walletName = v,
                );
              }
              final exists = wallets.any((w) => w.id == _walletId);
              final currentId = exists ? _walletId : wallets.first.id;
              if (!exists) {
                _walletId = currentId;
                _walletName = (wallets.first.data()['name'] ?? 'Dompet').toString();
              }

              final toExists = wallets.any((w) => w.id == _toWalletId);
              final currentToId = toExists ? _toWalletId : wallets.last.id;
              if (isTransfer && !toExists) {
                _toWalletId = currentToId;
                _toWalletName = (wallets.last.data()['name'] ?? 'Dompet').toString();
              }

              return Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: currentId,
                    decoration: InputDecoration(
                      labelText: isTransfer ? 'Dari Dompet (Asal)' : 'Pilih Dompet / Pos Kas',
                      border: const OutlineInputBorder(),
                    ),
                    items: wallets
                        .map((w) => DropdownMenuItem(value: w.id, child: Text((w.data()['name'] ?? 'Dompet').toString())))
                        .toList(),
                    onChanged: (id) {
                      if (id == null) return;
                      final found = wallets.firstWhere((w) => w.id == id);
                      setState(() {
                        _walletId = id;
                        _walletName = (found.data()['name'] ?? 'Dompet').toString();
                      });
                    },
                  ),
                  if (isTransfer) ...[
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: currentToId,
                      decoration: const InputDecoration(
                        labelText: 'Ke Dompet (Tujuan)',
                        border: OutlineInputBorder(),
                      ),
                      items: wallets
                          .map((w) => DropdownMenuItem(value: w.id, child: Text((w.data()['name'] ?? 'Dompet').toString())))
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        final found = wallets.firstWhere((w) => w.id == id);
                        setState(() {
                          _toWalletId = id;
                          _toWalletName = (found.data()['name'] ?? 'Dompet').toString();
                        });
                      },
                    ),
                  ],
                ],
              );
            },
          ),
          if (isDebt) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _debtStatus,
              decoration: const InputDecoration(labelText: 'Status Hutang / Piutang', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Belum Lunas', child: Text('Belum Lunas')),
                DropdownMenuItem(value: 'Lunas', child: Text('Lunas')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _debtStatus = v);
              },
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(labelText: 'Catatan / Keterangan', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          const Text('Ikon Kategori:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kIconOptions.map((opt) {
              final selected = opt.key == _selectedIconKey;
              return GestureDetector(
                onTap: () => setState(() => _selectedIconKey = opt.key),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: selected ? opt.color : opt.color.withOpacity(0.2),
                  child: Icon(opt.icon, size: 20, color: selected ? Colors.white : opt.color),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
              onPressed: _saving ? null : _save,
              child: const Text('Simpan Transaksi', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= 3. HALAMAN LAPORAN & RENTANG WAKTU =======================
class ReportPage extends StatefulWidget {
  final User user;
  final String userName;
  final String role;
  final String storeId;
  const ReportPage({super.key, required this.user, required this.userName, required this.role, required this.storeId});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  String _range = 'Bulan';
  final _ranges = const ['Hari', 'Minggu', 'Bulan', 'Kuartal', 'Tahun', 'Semua'];

  bool _inRange(DateTime dt) {
    final now = DateTime.now();
    switch (_range) {
      case 'Hari':
        return dt.year == now.year && dt.month == now.month && dt.day == now.day;
      case 'Minggu':
        return now.difference(dt).inDays <= 7;
      case 'Bulan':
        return dt.year == now.year && dt.month == now.month;
      case 'Kuartal':
        return now.difference(dt).inDays <= 92;
      case 'Tahun':
        return dt.year == now.year;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Laba/Rugi')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: _ranges.map((r) {
                final sel = r == _range;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(r),
                    selected: sel,
                    selectedColor: kGold,
                    labelStyle: TextStyle(color: sel ? Colors.black : Colors.white),
                    onSelected: (_) => setState(() => _range = r),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: StreamBuilder<FsSnapshot>(
              stream: FirebaseFirestore.instance.collection('transactions').where('storeId', isEqualTo: widget.storeId).snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: kGold));
                num omzet = 0, hpp = 0, beban = 0, modal = 0, prive = 0, asetBeli = 0, hutang = 0, piutang = 0;
                final Map<String, num> perCategory = {};

                for (final doc in snap.data!.docs) {
                  final d = doc.data();
                  final ts = d['date'] as Timestamp?;
                  final dt = ts?.toDate() ?? DateTime.now();
                  if (!_inRange(dt)) continue;
                  final amt = (d['amount'] ?? 0) as num;
                  final cat = (d['category'] ?? 'Lainnya').toString();
                  final t = (d['type'] ?? '').toString();
                  if (t == 'income') omzet += amt;
                  if (t == 'hpp') hpp += amt;
                  if (t == 'expense') beban += amt;
                  if (t == 'asset_buy') asetBeli += amt;
                  if (t == 'equity_in') modal += amt;
                  if (t == 'equity_out') prive += amt;
                  if (t == 'hutang' && (d['debtStatus'] ?? 'Belum Lunas') != 'Lunas') hutang += amt;
                  if (t == 'piutang' && (d['debtStatus'] ?? 'Belum Lunas') != 'Lunas') piutang += amt;
                  if (t != 'transfer') {
                    perCategory[cat] = (perCategory[cat] ?? 0) + amt;
                  }
                }

                final labaKotor = omzet - hpp;
                final labaBersih = labaKotor - beban;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _row('Pendapatan / Omzet Murni', omzet, kGreen),
                            _row('HPP (Bahan Baku)', -hpp, kRed),
                            const Divider(),
                            _row('Laba Kotor', labaKotor, labaKotor >= 0 ? kGreen : kRed),
                            _row('Beban Operasional', -beban, kRed),
                            const Divider(),
                            _row('LABA / RUGI BERSIH', labaBersih, labaBersih >= 0 ? kGold : kRed),
                            const SizedBox(height: 12),
                            _row('Beli Aset Tetap (Investasi)', asetBeli, kGold),
                            _row('Modal Disetor (Ekuitas)', modal, kGold),
                            _row('Prive Owner (Non-Beban)', prive, kTextMuted),
                            _row('Hutang Belum Lunas', hutang, kOrange),
                            _row('Piutang Belum Lunas', piutang, kBlue),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Rincian per Kategori', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...perCategory.entries.map((e) => Card(
                          child: ListTile(
                            title: Text(e.key),
                            trailing: Text(formatRupiah(e.value), style: const TextStyle(color: kGold, fontWeight: FontWeight.bold)),
                          ),
                        )),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, num val, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(formatRupiah(val), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ======================= 4. HALAMAN PENGATURAN =======================
class SettingsPage extends StatelessWidget {
  final User user;
  final String userName;
  final String role;
  final String storeId;
  final String storeName;
  final bool notifIn, notifOut, notifCreate, notifUpdate, notifDelete;
  final String customToneName;
  final Function(bool, bool, bool, bool, bool, String) onPrefsChanged;

  const SettingsPage({
    super.key,
    required this.user,
    required this.userName,
    required this.role,
    required this.storeId,
    required this.storeName,
    required this.notifIn,
    required this.notifOut,
    required this.notifCreate,
    required this.notifUpdate,
    required this.notifDelete,
    required this.customToneName,
    required this.onPrefsChanged,
  });

  Future<void> _savePref(String key, bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, val);
  }

  Future<void> _pickAudioTone(BuildContext context) async {
    final res = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (res != null && res.files.single.name.isNotEmpty) {
      final name = res.files.single.name;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('custom_tone_name', name);
      onPrefsChanged(notifIn, notifOut, notifCreate, notifUpdate, notifDelete, name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nada notifikasi dipilih: $name')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: kGold, child: Icon(Icons.menu_book, color: Colors.black)),
              title: const Text('Panduan Standar Akuntansi UMKM', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('SAK EMKM, arus kas, penyusutan aset & contoh salah vs benar'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GuidePage())),
            ),
          ),
          if (role == 'owner')
            Card(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: kBlue, child: Icon(Icons.group, color: Colors.white)),
                title: const Text('Kelola Tim & Akses', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Tambah / nonaktifkan / hapus akun Kepala Toko & Karyawan'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TeamManagementPage(storeId: storeId, storeName: storeName, actorName: userName)),
                ),
              ),
            ),
          const SizedBox(height: 20),
          const Text('Pengaturan Notifikasi Real-Time', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kGold)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.music_note, color: kGold),
              title: const Text('Nada Notifikasi'),
              subtitle: Text(customToneName),
              trailing: TextButton(
                onPressed: () => _pickAudioTone(context),
                child: const Text('Pilih Nada'),
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Transaksi / Barang Masuk'),
                  value: notifIn,
                  activeColor: kGold,
                  onChanged: (v) {
                    _savePref('notif_in', v);
                    onPrefsChanged(v, notifOut, notifCreate, notifUpdate, notifDelete, customToneName);
                  },
                ),
                SwitchListTile(
                  title: const Text('Transaksi / Barang Keluar'),
                  value: notifOut,
                  activeColor: kGold,
                  onChanged: (v) {
                    _savePref('notif_out', v);
                    onPrefsChanged(notifIn, v, notifCreate, notifUpdate, notifDelete, customToneName);
                  },
                ),
                SwitchListTile(
                  title: const Text('Input Data / Dompet Baru'),
                  value: notifCreate,
                  activeColor: kGold,
                  onChanged: (v) {
                    _savePref('notif_create', v);
                    onPrefsChanged(notifIn, notifOut, v, notifUpdate, notifDelete, customToneName);
                  },
                ),
                SwitchListTile(
                  title: const Text('Perubahan / Edit Data'),
                  value: notifUpdate,
                  activeColor: kGold,
                  onChanged: (v) {
                    _savePref('notif_update', v);
                    onPrefsChanged(notifIn, notifOut, notifCreate, v, notifDelete, customToneName);
                  },
                ),
                SwitchListTile(
                  title: const Text('Penghapusan Data'),
                  value: notifDelete,
                  activeColor: kGold,
                  onChanged: (v) {
                    _savePref('notif_delete', v);
                    onPrefsChanged(notifIn, notifOut, notifCreate, notifUpdate, v, customToneName);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= HALAMAN PANDUAN SAK EMKM LENGKAP =======================
class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panduan Akuntansi UMKM')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _guideCard(
            '1. Tiga Aliran Kas Wajib Dipisah (SAK EMKM)',
            '• Operasional: Jualan ayam/minuman, beli bahan baku (HPP), bayar gaji/listrik.\n'
            '• Investasi: Beli alat besar (kompor, freezer, deep fryer). Jangan langsung dianggap biaya rugi 1 hari.\n'
            '• Pendanaan: Modal disetor owner, saldo awal dompet, prive (tarik pribadi), dan pinjaman/hutang.',
          ),
          _guideCard(
            '2. Cara Membaca Laba Kotor vs Laba Bersih',
            '• Laba Kotor = Omzet Penjualan − HPP (Ayam, bumbu, beras, gas, kemasan).\n'
            '• Laba Bersih = Laba Kotor − Beban Operasional (Gaji, listrik, sewa, bensin).\n'
            '• Transfer antar dompet, modal, saldo awal, dan prive TIDAK BOLEH masuk hitungan Laba/Rugi.',
          ),
          _guideCard(
            '3. Penyusutan Aset Tetap (Depresiasi)',
            'Contoh: Beli freezer Rp 3.600.000 untuk dipakai 36 bulan (3 tahun).\n'
            '• Saat beli: Catat sebagai "Pembelian Aset Tetap" (tidak langsung bikin rugi bulan ini).\n'
            '• Tiap bulan: Catat "Penyusutan Aset Bulanan" sebesar Rp 100.000 (Rp 3.600.000 ÷ 36).',
          ),
          _guideCard(
            '4. Contoh Salah vs Benar (Wajib Dipahami Tim)',
            '❌ SALAH: Modal awal Rp 2.000.000 dicatat sebagai Pemasukan Penjualan.\n'
            '✅ BENAR: Catat sebagai "Modal Disetor / Saldo Awal".\n\n'
            '❌ SALAH: Tarik tunai Rekening ke Kasir dicatat Pengeluaran & Pemasukan.\n'
            '✅ BENAR: Catat sebagai "Transfer Antar Dompet".\n\n'
            '❌ SALAH: Jajan / ojek pribadi owner masuk Beban Toko.\n'
            '✅ BENAR: Catat sebagai "Prive / Tarik Pribadi Owner".\n\n'
            '❌ SALAH: Pelanggan bon / belum bayar dianggap sudah lunas.\n'
            '✅ BENAR: Catat sebagai "Piutang Pelanggan" status Belum Lunas, lalu ubah jadi Lunas saat dibayar.',
          ),
          _guideCard(
            '5. Hak Akses & Keamanan Data',
            '• Owner: Akses penuh, kelola tim, cabut/hapus akses staf, hapus data (wajib konfirmasi).\n'
            '• Kepala Toko: Tambah/edit dompet & transaksi, hapus transaksi (wajib konfirmasi).\n'
            '• Karyawan: Mencatat transaksi harian & melihat panduan.',
          ),
        ],
      ),
    );
  }

  Widget _guideCard(String title, String body) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: kGold, fontSize: 15)),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(height: 1.45, color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

// ======================= KELOLA TIM (AKTIF / MENUNGGU / CABUT / HAPUS) =======================
class TeamManagementPage extends StatefulWidget {
  final String storeId;
  final String storeName;
  final String actorName;
  const TeamManagementPage({super.key, required this.storeId, required this.storeName, required this.actorName});

  @override
  State<TeamManagementPage> createState() => _TeamManagementPageState();
}

class _TeamManagementPageState extends State<TeamManagementPage> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String _role = 'karyawan';
  String _status = 'active';
  bool _obscurePassword = true;
  bool _loading = false;

  Future<void> _addMember() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama, email, dan password minimal 6 karakter.')),
      );
      return;
    }

    final ok = await showActionConfirmDialog(
      context,
      title: 'Konfirmasi Tambah Anggota',
      message: 'Daftarkan "$name" ($email) sebagai ${_role.toUpperCase()} dengan status ${_status.toUpperCase()}?',
      confirmText: 'Daftarkan',
    );
    if (!ok) return;

    setState(() => _loading = true);
    try {
      final tempApp = await Firebase.initializeApp(
        name: 'tempCreate_${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      final cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
        email: email,
        password: pass,
      );
      await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
        'name': name,
        'email': email,
        'role': _role,
        'storeId': widget.storeId,
        'storeName': widget.storeName,
        'status': _status,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await tempApp.delete();
      _nameCtrl.clear();
      _emailCtrl.clear();
      _passCtrl.clear();
      await recordActivityLog(
        storeId: widget.storeId,
        action: 'create',
        message: 'Mendaftarkan anggota tim: $name (${_role.toUpperCase()})',
        actorName: widget.actorName,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Anggota tim berhasil ditambahkan!')));
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? 'Gagal menambah anggota'), backgroundColor: kRed));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Kelola Tim ${widget.storeName}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tambah Anggota Baru', style: TextStyle(fontWeight: FontWeight.bold, color: kGold, fontSize: 16)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Lengkap', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password Awal (min. 6 karakter)',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: kGold),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _role,
                    decoration: const InputDecoration(labelText: 'Peran / Hak Akses', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'kepala_toko', child: Text('Kepala Toko')),
                      DropdownMenuItem(value: 'karyawan', child: Text('Karyawan')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _role = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _status,
                    decoration: const InputDecoration(labelText: 'Status Akses Awal', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Aktif (Langsung Bisa Login)')),
                      DropdownMenuItem(value: 'pending', child: Text('Menunggu (Tahan Akses Dulu)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _status = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black),
                      onPressed: _loading ? null : _addMember,
                      child: const Text('Daftarkan Anggota', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Daftar Anggota Tim', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          StreamBuilder<FsSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').where('storeId', isEqualTo: widget.storeId).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: kGold));
              final docs = snap.data!.docs;
              return Column(
                children: docs.map((doc) {
                  final d = doc.data();
                  final name = (d['name'] ?? 'Tanpa Nama').toString();
                  final email = (d['email'] ?? '').toString();
                  final role = (d['role'] ?? 'karyawan').toString().toUpperCase();
                  final status = (d['status'] ?? 'active').toString();
                  final statusColor = status == 'active'
                      ? kGreen
                      : status == 'pending'
                          ? kOrange
                          : kRed;

                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: statusColor.withOpacity(0.2), child: Icon(Icons.person, color: statusColor)),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('$email • $role\nStatus: ${status.toUpperCase()}'),
                      isThreeLine: true,
                      trailing: role == 'OWNER'
                          ? null
                          : PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'active' || v == 'pending' || v == 'revoked') {
                                  final ok = await showActionConfirmDialog(
                                    context,
                                    title: 'Ubah Status Akses?',
                                    message: 'Ubah status akses "$name" menjadi ${v.toUpperCase()}?',
                                    confirmText: 'Ubah',
                                    confirmColor: v == 'revoked' ? kRed : kGold,
                                  );
                                  if (!ok) return;
                                  await FirebaseFirestore.instance.collection('users').doc(doc.id).update({'status': v});
                                  await recordActivityLog(
                                    storeId: widget.storeId,
                                    action: 'update',
                                    message: 'Status akses $name diubah ke ${v.toUpperCase()}',
                                    actorName: widget.actorName,
                                  );
                                } else if (v == 'delete') {
                                  final ok = await showDeleteConfirmDialog(context, 'Hapus Anggota Tim', name);
                                  if (!ok) return;
                                  await FirebaseFirestore.instance.collection('users').doc(doc.id).delete();
                                  await recordActivityLog(
                                    storeId: widget.storeId,
                                    action: 'delete',
                                    message: 'Menghapus anggota tim: $name',
                                    actorName: widget.actorName,
                                  );
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'active', child: Text('Aktifkan Akses')),
                                PopupMenuItem(value: 'pending', child: Text('Tahan (Menunggu)')),
                                PopupMenuItem(value: 'revoked', child: Text('Cabut Akses (Blokir)', style: TextStyle(color: kOrange))),
                                PopupMenuItem(value: 'delete', child: Text('Hapus Akun dari Toko', style: TextStyle(color: kRed))),
                              ],
                            ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
