import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 10));
    runApp(const LaporanKeuanganApp());
  } catch (e) {
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Gagal inisialisasi Firebase:\n\n$e',
                style: const TextStyle(color: Colors.redAccent, fontSize: 15),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// TEMA VISUAL: DARK SLATE & SOFT GOLD
// ==========================================
class AppColors {
  static const Color bgDark = Color(0xFF0F172A);
  static const Color surface = Color(0xFF1E293B);
  static const Color surfaceLight = Color(0xFF334155);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldSoft = Color(0xFFE5C158);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color income = Color(0xFF10B981);
  static const Color expense = Color(0xFFEF4444);
}

class LaporanKeuanganApp extends StatelessWidget {
  const LaporanKeuanganApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Laporan Keuangan by Putra',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bgDark,
        primaryColor: AppColors.gold,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.gold,
          secondary: AppColors.goldSoft,
          surface: AppColors.surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.gold,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.bgDark,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.surfaceLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.bgDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// Helper format Rupiah tanpa package eksternal tambahan
String formatRupiah(num amount) {
  final isNegative = amount < 0;
  final str = amount.abs().toStringAsFixed(0);
  final buffer = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
    buffer.write(str[i]);
  }
  return '${isNegative ? '-' : ''}Rp ${buffer.toString()}';
}

// ==========================================
// AUTH GATE (CEK LOGIN OTOMATIS)
// ==========================================
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          return DashboardScreen(user: snapshot.data!);
        }
        return const LoginScreen();
      },
    );
  }
}

// ==========================================
// HALAMAN LOGIN & DAFTAR AKUN OWNER
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegisterMode = false;
  bool _isLoading = false;
  String? _error;

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.length < 6) {
      setState(() {
        _error = 'Isi email dengan benar dan password minimal 6 karakter.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      if (_isRegisterMode) {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = cred.user;
        if (user != null) {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'name': name.isEmpty ? 'Owner GOLD SARO' : name,
            'email': email,
            'role': 'owner',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _error = e.message ?? 'Proses gagal. Periksa email dan password.';
      });
    } catch (e) {
      setState(() {
        _error = 'Terjadi kesalahan: $e';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo GOLD SARO
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/logo.png',
                    width: 96,
                    height: 96,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.gold, width: 2),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 48,
                          color: AppColors.gold,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'GOLD SARO',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Laporan Keuangan by Putra',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 28),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isRegisterMode ? 'Daftar Akun Owner' : 'Masuk ke Aplikasi',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        if (_isRegisterMode) ...[
                          TextField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Nama Lengkap Owner',
                              prefixIcon: Icon(Icons.person_outline, color: AppColors.gold),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined, color: AppColors.gold),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Password (min. 6 karakter)',
                            prefixIcon: Icon(Icons.lock_outline, color: AppColors.gold),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(color: AppColors.expense, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.bgDark,
                                    ),
                                  )
                                : Text(_isRegisterMode ? 'DAFTAR SEBAGAI OWNER' : 'MASUK'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    _isRegisterMode = !_isRegisterMode;
                                    _error = null;
                                  });
                                },
                          child: Text(
                            _isRegisterMode
                                ? 'Sudah punya akun? Masuk di sini'
                                : 'Daftar Akun Owner (Setup Pertama)',
                            style: const TextStyle(color: AppColors.goldSoft, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// DASHBOARD UTAMA (MULTI-ROLE)
// ==========================================
class DashboardScreen extends StatefulWidget {
  final User user;
  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _role = 'karyawan';
  String _userName = '';
  bool _loadingRole = true;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        setState(() {
          _role = (data['role'] ?? 'karyawan').toString();
          _userName = (data['name'] ?? '').toString();
        });
      }
    } catch (_) {
      // Tetap gunakan default karyawan jika dokumen belum ada
    } finally {
      if (mounted) setState(() => _loadingRole = false);
    }
  }

  bool get isOwner => _role == 'owner';
  bool get isKepalaToko => _role == 'kepala_toko';

  String get roleLabel {
    final prefix = _userName.isNotEmpty ? '$_userName • ' : '';
    if (isOwner) return '${prefix}OWNER';
    if (isKepalaToko) return '${prefix}KEPALA TOKO';
    return '${prefix}KARYAWAN';
  }

  void _showAddTransactionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddTransactionSheet(userId: widget.user.uid, role: _role),
    );
  }

  void _openTeamManagement() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeamManagementScreen()),
    );
  }

  Future<void> _toggleLock(DocumentSnapshot doc) async {
    final currentLock = (doc.data() as Map<String, dynamic>)['isLocked'] == true;
    await doc.reference.update({'isLocked': !currentLock});
  }

  Future<void> _voidTransaction(DocumentSnapshot doc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus / Void Transaksi?', style: TextStyle(color: AppColors.gold)),
        content: const Text('Tindakan ini akan menandai transaksi sebagai void.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Void'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await doc.reference.update({'status': 'void'});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingRole) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      );
    }

    Query txQuery = FirebaseFirestore.instance
        .collection('transactions')
        .orderBy('createdAt', descending: true);

    if (!isOwner && !isKepalaToko) {
      txQuery = txQuery.where('createdBy', isEqualTo: widget.user.uid);
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('GOLD SARO', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            Text(roleLabel, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.group_add_rounded),
              tooltip: 'Kelola Tim',
              onPressed: _openTeamManagement,
            ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.bgDark,
        onPressed: _showAddTransactionSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Transaksi', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: txQuery.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Gagal memuat data:\n${snapshot.error}\n\nPastikan dokumen role Anda sudah dibuat di koleksi Firestore "users".',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.expense),
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.gold));
          }

          final docs = snapshot.data?.docs ?? [];
          num totalMasuk = 0;
          num totalKeluar = 0;

          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['status'] == 'void') continue;
            final amount = (data['amount'] ?? 0) as num;
            if (data['type'] == 'income') {
              totalMasuk += amount;
            } else {
              totalKeluar += amount;
            }
          }
          final saldo = totalMasuk - totalKeluar;

          return Column(
            children: [
              // Ringkasan Saldo
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: AppColors.gold.withValues(alpha: 0.4)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          'SALDO BERSIH',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12, letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatRupiah(saldo),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryBox(
                                label: 'Pemasukan',
                                amount: totalMasuk,
                                color: AppColors.income,
                                icon: Icons.arrow_downward_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SummaryBox(
                                label: 'Pengeluaran',
                                amount: totalKeluar,
                                color: AppColors.expense,
                                icon: Icons.arrow_upward_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Riwayat Transaksi',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ),
              ),

              // Daftar Transaksi
              Expanded(
                child: docs.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada transaksi.\nTekan tombol "+ Transaksi" di bawah.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final isIncome = data['type'] == 'income';
                          final isVoid = data['status'] == 'void';
                          final isLocked = data['isLocked'] == true;
                          final amount = (data['amount'] ?? 0) as num;
                          final desc = (data['description'] ?? '-').toString();
                          final category = (data['category'] ?? 'Umum').toString();

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isVoid
                                    ? AppColors.surfaceLight
                                    : (isIncome ? AppColors.income : AppColors.expense).withValues(alpha: 0.18),
                                child: Icon(
                                  isVoid
                                      ? Icons.block_rounded
                                      : (isIncome ? Icons.trending_up_rounded : Icons.trending_down_rounded),
                                  color: isVoid
                                      ? AppColors.textSecondary
                                      : (isIncome ? AppColors.income : AppColors.expense),
                                ),
                              ),
                              title: Text(
                                desc,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  decoration: isVoid ? TextDecoration.lineThrough : null,
                                  color: isVoid ? AppColors.textSecondary : AppColors.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '$category • ${isVoid ? 'VOID' : (isLocked ? 'TERKUNCI' : 'AKTIF')}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${isIncome ? '+' : '-'} ${formatRupiah(amount)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isVoid
                                          ? AppColors.textSecondary
                                          : (isIncome ? AppColors.income : AppColors.expense),
                                    ),
                                  ),
                                  if (isOwner && !isVoid)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        InkWell(
                                          onTap: () => _toggleLock(doc),
                                          child: Icon(
                                            isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                                            size: 16,
                                            color: AppColors.gold,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        InkWell(
                                          onTap: () => _voidTransaction(doc),
                                          child: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 16,
                                            color: AppColors.expense,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label;
  final num amount;
  final Color color;
  final IconData icon;

  const _SummaryBox({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.bgDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatRupiah(amount),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// HALAMAN KELOLA TIM (KHUSUS OWNER)
// ==========================================
class TeamManagementScreen extends StatefulWidget {
  const TeamManagementScreen({super.key});

  @override
  State<TeamManagementScreen> createState() => _TeamManagementScreenState();
}

class _TeamManagementScreenState extends State<TeamManagementScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'karyawan';
  bool _creating = false;

  Future<void> _createTeamMember() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama, email, dan password minimal 6 karakter.')),
      );
      return;
    }

    setState(() => _creating = true);
    FirebaseApp? secondaryApp;
    try {
      // Pakai instance Firebase sekunder agar akun Owner TIDAK ter-logout
      secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryUserCreate',
        options: Firebase.app().options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final newUid = cred.user?.uid;
      if (newUid != null) {
        await FirebaseFirestore.instance.collection('users').doc(newUid).set({
          'name': name,
          'email': email,
          'role': _selectedRole,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await secondaryAuth.signOut();

      _nameController.clear();
      _emailController.clear();
      _passwordController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Akun "$name" berhasil ditambahkan!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat akun: $e')),
        );
      }
    } finally {
      if (secondaryApp != null) {
        await secondaryApp.delete();
      }
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Tim GOLD SARO')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Tambah Anggota Tim Baru',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.gold),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email Login'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password Awal (min. 6 karakter)'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Kepala Toko'),
                          selected: _selectedRole == 'kepala_toko',
                          selectedColor: AppColors.gold.withValues(alpha: 0.3),
                          onSelected: (_) => setState(() => _selectedRole = 'kepala_toko'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Karyawan'),
                          selected: _selectedRole == 'karyawan',
                          selectedColor: AppColors.gold.withValues(alpha: 0.3),
                          onSelected: (_) => setState(() => _selectedRole = 'karyawan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _creating ? null : _createTeamMember,
                      child: _creating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgDark),
                            )
                          : const Text('TAMBAH AKUN'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Daftar Anggota Terdaftar',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.gold));
              }
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Text('Belum ada akun terdaftar.', style: TextStyle(color: AppColors.textSecondary));
              }
              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '-').toString();
                  final email = (data['email'] ?? '-').toString();
                  final role = (data['role'] ?? 'karyawan').toString().toUpperCase();
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                        child: const Icon(Icons.person_rounded, color: AppColors.gold),
                      ),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(email, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      trailing: Chip(
                        label: Text(role, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        backgroundColor: AppColors.surfaceLight,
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

// ==========================================
// FORM TAMBAH TRANSAKSI
// ==========================================
class AddTransactionSheet extends StatefulWidget {
  final String userId;
  final String role;
  const AddTransactionSheet({super.key, required this.userId, required this.role});

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController(text: 'Penjualan');
  String _type = 'income';
  bool _saving = false;

  Future<void> _save() async {
    final desc = _descController.text.trim();
    final amount = num.tryParse(_amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
    if (desc.isEmpty || amount <= 0) return;

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('transactions').add({
        'type': _type,
        'description': desc,
        'category': _categoryController.text.trim().isEmpty ? 'Umum' : _categoryController.text.trim(),
        'amount': amount,
        'createdBy': widget.userId,
        'createdByRole': widget.role,
        'createdAt': FieldValue.serverTimestamp(),
        'status': widget.role == 'owner' ? 'verified' : 'pending_owner',
        'isLocked': false,
      });
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tambah Transaksi Baru',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.gold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Pemasukan'),
                  selected: _type == 'income',
                  selectedColor: AppColors.income.withValues(alpha: 0.25),
                  onSelected: (_) => setState(() {
                    _type = 'income';
                    _categoryController.text = 'Penjualan';
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChoiceChip(
                  label: const Text('Pengeluaran'),
                  selected: _type == 'expense',
                  selectedColor: AppColors.expense.withValues(alpha: 0.25),
                  onSelected: (_) => setState(() {
                    _type = 'expense';
                    _categoryController.text = 'Belanja Bahan';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _descController,
            decoration: const InputDecoration(labelText: 'Keterangan (mis: Ayam Serai 5 porsi)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _categoryController,
            decoration: const InputDecoration(labelText: 'Kategori'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bgDark),
                    )
                  : const Text('SIMPAN TRANSAKSI'),
            ),
          ),
        ],
      ),
    );
  }
}
