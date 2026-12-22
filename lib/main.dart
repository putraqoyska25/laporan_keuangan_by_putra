import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

// ======================= 50 ICON REGISTRY (35 DASAR + 15 DIDOWNLOAD) =======================
class AppIconOption {
  final String key;
  final String label;
  final IconData fallbackIcon;
  final Color color;
  final String tab; // 'dasar' atau 'didownload'
  final bool isSystemLocked;

  const AppIconOption(
    this.key,
    this.label,
    this.fallbackIcon,
    this.color, {
    required this.tab,
    this.isSystemLocked = false,
  });
}

const List<AppIconOption> kIconOptions = [
  // --- TAB DASAR (35 IKON = 7 BARIS x 5 KOLOM) ---
  AppIconOption('ic_wallet_cash', 'Tunai', Icons.account_balance_wallet, Color(0xFFE67E22), tab: 'dasar'),
  AppIconOption('ic_bank_account', 'Bank', Icons.account_balance, Color(0xFF3498DB), tab: 'dasar'),
  AppIconOption('ic_vault_safe', 'Brankas', Icons.savings, Color(0xFF2ECC71), tab: 'dasar'),
  AppIconOption('ic_piggy_reserve', 'Cadangan', Icons.savings_outlined, Color(0xFF1ABC9C), tab: 'dasar'),
  AppIconOption('ic_capital_setor', 'Modal', Icons.trending_up, Color(0xFFE8C547), tab: 'dasar'),
  AppIconOption('ic_card_debit', 'Debit', Icons.credit_card, Color(0xFF2980B9), tab: 'dasar'),
  AppIconOption('ic_qr_payment', 'QRIS', Icons.qr_code_2, Color(0xFF9B59B6), tab: 'dasar'),
  AppIconOption('ic_money_stack', 'Uang Tunai', Icons.payments, Color(0xFF27AE60), tab: 'dasar'),
  AppIconOption('ic_coin_change', 'Receh', Icons.monetization_on, Color(0xFFF1C40F), tab: 'dasar'),
  AppIconOption('ic_prive_owner', 'Prive', Icons.person_outline, Color(0xFFE74C3C), tab: 'dasar'),
  AppIconOption('ic_sales_food', 'Makanan', Icons.restaurant, Color(0xFFF39C12), tab: 'dasar'),
  AppIconOption('ic_sales_drink', 'Minuman', Icons.local_cafe, Color(0xFF9B59B6), tab: 'dasar'),
  AppIconOption('ic_sales_other', 'Usaha Lain', Icons.store, Color(0xFF2ECC71), tab: 'dasar'),
  AppIconOption('ic_raw_food', 'Bahan Baku', Icons.inventory_2, Color(0xFF1ABC9C), tab: 'dasar'),
  AppIconOption('ic_dry_goods', 'Bumbu/Kering', Icons.kitchen, Color(0xFF16A085), tab: 'dasar'),
  AppIconOption('ic_cooking_oil', 'Minyak', Icons.opacity, Color(0xFFF1C40F), tab: 'dasar'),
  AppIconOption('ic_packaging_box', 'Kemasan', Icons.inventory, Color(0xFFD35400), tab: 'dasar'),
  AppIconOption('ic_kitchen_refill', 'Isi Ulang', Icons.local_dining, Color(0xFFE67E22), tab: 'dasar'),
  AppIconOption('ic_basket_market', 'Belanja', Icons.shopping_basket, Color(0xFF2ECC71), tab: 'dasar'),
  AppIconOption('ic_pos_register', 'Kasir', Icons.point_of_sale, Color(0xFFE8C547), tab: 'dasar'),
  AppIconOption('ic_fuel_bbm', 'Bensin/BBM', Icons.local_gas_station, Color(0xFFD35400), tab: 'dasar'),
  AppIconOption('ic_courier_ojek', 'Ojek/Kurir', Icons.two_wheeler, Color(0xFF3498DB), tab: 'dasar'),
  AppIconOption('ic_parking_p', 'Parkir', Icons.local_parking, Color(0xFF2980B9), tab: 'dasar'),
  AppIconOption('ic_vehicle_service', 'Servis', Icons.build, Color(0xFF7F8C8D), tab: 'dasar'),
  AppIconOption('ic_delivery_van', 'Ongkir', Icons.local_shipping, Color(0xFF16A085), tab: 'dasar'),
  AppIconOption('ic_bill_electricity', 'Listrik', Icons.bolt, Color(0xFFF1C40F), tab: 'dasar'),
  AppIconOption('ic_bill_water', 'Air', Icons.water_drop, Color(0xFF3498DB), tab: 'dasar'),
  AppIconOption('ic_bill_gas', 'Gas', Icons.local_fire_department, Color(0xFFE74C3C), tab: 'dasar'),
  AppIconOption('ic_bill_internet', 'Internet', Icons.wifi, Color(0xFF9B59B6), tab: 'dasar'),
  AppIconOption('ic_bill_phone', 'Telepon', Icons.phone_android, Color(0xFF2ECC71), tab: 'dasar'),
  AppIconOption('ic_rent_place', 'Sewa', Icons.storefront, Color(0xFF8E44AD), tab: 'dasar'),
  AppIconOption('ic_tool_repair', 'Perawatan', Icons.handyman, Color(0xFF95A5A6), tab: 'dasar'),
  AppIconOption('ic_payroll_salary', 'Gaji', Icons.badge, Color(0xFF2980B9), tab: 'dasar'),
  AppIconOption('ic_bonus_meal', 'Bonus/Makan', Icons.card_giftcard, Color(0xFFE67E22), tab: 'dasar'),
  AppIconOption('ic_fixed_asset', 'Aset Tetap', Icons.business_center, Color(0xFFE8C547), tab: 'dasar'),

  // --- TAB DIDOWNLOAD (15 IKON = 3 BARIS x 5 KOLOM) ---
  AppIconOption('ic_bill_other', 'Tagihan Lain', Icons.receipt_long, Color(0xFF7F8C8D), tab: 'didownload'),
  AppIconOption('ic_toll_road', 'Tol', Icons.directions_car, Color(0xFF34495E), tab: 'didownload'),
  AppIconOption('ic_tire_wheel', 'Ban/Roda', Icons.tire_repair, Color(0xFF95A5A6), tab: 'didownload'),
  AppIconOption('ic_route_gps', 'Rute', Icons.route, Color(0xFF1ABC9C), tab: 'didownload'),
  AppIconOption('ic_tax_retribusi', 'Pajak', Icons.gavel, Color(0xFFC0392B), tab: 'didownload'),
  AppIconOption('ic_insurance_cover', 'Asuransi', Icons.verified_user, Color(0xFF2980B9), tab: 'didownload'),
  AppIconOption('ic_depreciation', 'Penyusutan', Icons.trending_down, Color(0xFFE74C3C), tab: 'didownload'),
  AppIconOption('ic_investment_fund', 'Investasi', Icons.pie_chart, Color(0xFFE8C547), tab: 'didownload'),
  AppIconOption('ic_transfer_out', 'Transfer Keluar', Icons.call_made, Color(0xFF7F8C8D), tab: 'didownload', isSystemLocked: true),
  AppIconOption('ic_transfer_in', 'Transfer Masuk', Icons.call_received, Color(0xFF2ECC71), tab: 'didownload', isSystemLocked: true),
  AppIconOption('ic_receivable_new', 'Piutang Baru', Icons.note_add, Color(0xFF3498DB), tab: 'didownload', isSystemLocked: true),
  AppIconOption('ic_receivable_collect', 'Tagih Piutang', Icons.request_quote, Color(0xFF2ECC71), tab: 'didownload', isSystemLocked: true),
  AppIconOption('ic_payable_new', 'Hutang Baru', Icons.assignment_late, Color(0xFFE67E22), tab: 'didownload', isSystemLocked: true),
  AppIconOption('ic_payable_pay', 'Bayar Hutang', Icons.task_alt, Color(0xFF27AE60), tab: 'didownload', isSystemLocked: true),
  AppIconOption('ic_audit_lock', 'Audit/Kunci', Icons.lock, Color(0xFFE8C547), tab: 'didownload', isSystemLocked: true),
];

AppIconOption getIconOption(String? key) {
  if (key == null || key.isEmpty) {
    return kIconOptions.first;
  }
  return kIconOptions.firstWhere(
    (e) => e.key == key,
    orElse: () => kIconOptions.firstWhere(
      (e) => e.key == 'ic_pos_register',
      orElse: () => kIconOptions.first,
    ),
  );
}

bool isSystemLockedIcon(String key) {
  return kIconOptions.any((e) => e.key == key && e.isSystemLocked);
}

Widget buildAppIcon(String? iconKey, {double radius = 20, bool selected = false}) {
  final opt = getIconOption(iconKey);
  final bg = selected ? opt.color : opt.color.withOpacity(0.2);
  final fg = selected ? Colors.white : opt.color;

  return CircleAvatar(
    radius: radius,
    backgroundColor: bg,
    child: Padding(
      padding: EdgeInsets.all(radius * 0.28),
      child: Image.asset(
        'assets/icons/${opt.key}.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(opt.fallbackIcon, size: radius * 0.95, color: fg),
      ),
    ),
  );
}

// ======================= KATEGORI STANDAR SAK EMKM (3 TAB + POHON) =======================
class TxCategory {
  final String name;
  final String parent;
  final String tab; // 'PENGELUARAN', 'PEMASUKAN', 'HUTANG / PIUTANG'
  final String type; // income, hpp, expense, asset_buy, equity_in, equity_out, hutang, piutang, hutang_pay, piutang_collect, transfer
  final String defaultIconKey;
  final bool isNonCash;
  final bool isSystemLocked;

  const TxCategory({
    required this.name,
    required this.parent,
    required this.tab,
    required this.type,
    required this.defaultIconKey,
    this.isNonCash = false,
    this.isSystemLocked = false,
  });
}

const List<TxCategory> kCategories = [
  // --- TAB PEMASUKAN ---
  TxCategory(name: 'Penjualan Makanan & Menu', parent: 'Pendapatan Usaha', tab: 'PEMASUKAN', type: 'income', defaultIconKey: 'ic_sales_food'),
  TxCategory(name: 'Penjualan Minuman', parent: 'Pendapatan Usaha', tab: 'PEMASUKAN', type: 'income', defaultIconKey: 'ic_sales_drink'),
  TxCategory(name: 'Pendapatan Usaha Lain', parent: 'Pendapatan Usaha', tab: 'PEMASUKAN', type: 'income', defaultIconKey: 'ic_sales_other'),
  TxCategory(name: 'Modal Disetor / Saldo Awal', parent: 'Non-Operasional & Modal', tab: 'PEMASUKAN', type: 'equity_in', defaultIconKey: 'ic_capital_setor'),
  TxCategory(name: 'Transfer Masuk Antar Dompet', parent: 'Sistem Transfer', tab: 'PEMASUKAN', type: 'transfer', defaultIconKey: 'ic_transfer_in', isSystemLocked: true),

  // --- TAB PENGELUARAN ---
  TxCategory(name: 'Belanja & Bahan Baku', parent: 'HPP & Bahan Baku', tab: 'PENGELUARAN', type: 'hpp', defaultIconKey: 'ic_raw_food'),
  TxCategory(name: 'Bumbu & Bahan Kering', parent: 'HPP & Bahan Baku', tab: 'PENGELUARAN', type: 'hpp', defaultIconKey: 'ic_dry_goods'),
  TxCategory(name: 'Minyak Goreng & Gas Produksi', parent: 'HPP & Bahan Baku', tab: 'PENGELUARAN', type: 'hpp', defaultIconKey: 'ic_cooking_oil'),
  TxCategory(name: 'Kemasan & Plastik', parent: 'HPP & Bahan Baku', tab: 'PENGELUARAN', type: 'hpp', defaultIconKey: 'ic_packaging_box'),
  TxCategory(name: 'Gaji & Upah Karyawan', parent: 'Beban SDM', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_payroll_salary'),
  TxCategory(name: 'Bonus & Uang Makan', parent: 'Beban SDM', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_bonus_meal'),
  TxCategory(name: 'Bensin / BBM', parent: 'Transportasi & Jalan', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_fuel_bbm'),
  TxCategory(name: 'Ojek, Kurir & Ongkir', parent: 'Transportasi & Jalan', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_courier_ojek'),
  TxCategory(name: 'Parkir', parent: 'Transportasi & Jalan', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_parking_p'),
  TxCategory(name: 'Perawatan Kendaraan', parent: 'Transportasi & Jalan', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_vehicle_service'),
  TxCategory(name: 'Listrik', parent: 'Tagihan & Utilitas', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_bill_electricity'),
  TxCategory(name: 'Air', parent: 'Tagihan & Utilitas', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_bill_water'),
  TxCategory(name: 'Gas', parent: 'Tagihan & Utilitas', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_bill_gas'),
  TxCategory(name: 'Internet', parent: 'Tagihan & Utilitas', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_bill_internet'),
  TxCategory(name: 'Telepon & Pulsa', parent: 'Tagihan & Utilitas', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_bill_phone'),
  TxCategory(name: 'Tagihan Lainnya', parent: 'Tagihan & Utilitas', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_bill_other'),
  TxCategory(name: 'Sewa Tempat', parent: 'Tempat & Alat', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_rent_place'),
  TxCategory(name: 'Perawatan Alat', parent: 'Tempat & Alat', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_tool_repair'),
  TxCategory(name: 'Penyusutan Aset Bulanan', parent: 'Non-Kas (Akuntansi)', tab: 'PENGELUARAN', type: 'expense', defaultIconKey: 'ic_depreciation', isNonCash: true),
  TxCategory(name: 'Pembelian Aset Tetap', parent: 'Investasi & Non-Operasional', tab: 'PENGELUARAN', type: 'asset_buy', defaultIconKey: 'ic_fixed_asset'),
  TxCategory(name: 'Prive / Tarik Pribadi Owner', parent: 'Investasi & Non-Operasional', tab: 'PENGELUARAN', type: 'equity_out', defaultIconKey: 'ic_prive_owner'),
  TxCategory(name: 'Transfer Keluar Antar Dompet', parent: 'Sistem Transfer', tab: 'PENGELUARAN', type: 'transfer', defaultIconKey: 'ic_transfer_out', isSystemLocked: true),

  // --- TAB HUTANG / PIUTANG ---
  TxCategory(name: 'Hutang / Talangan Baru', parent: 'Kewajiban (Hutang)', tab: 'HUTANG / PIUTANG', type: 'hutang', defaultIconKey: 'ic_payable_new', isSystemLocked: true),
  TxCategory(name: 'Pembayaran Kembali Hutang', parent: 'Kewajiban (Hutang)', tab: 'HUTANG / PIUTANG', type: 'hutang_pay', defaultIconKey: 'ic_payable_pay', isSystemLocked: true),
  TxCategory(name: 'Piutang Pelanggan Baru', parent: 'Hak Tagih (Piutang)', tab: 'HUTANG / PIUTANG', type: 'piutang', defaultIconKey: 'ic_receivable_new', isSystemLocked: true),
  TxCategory(name: 'Penagihan / Pelunasan Piutang', parent: 'Hak Tagih (Piutang)', tab: 'HUTANG / PIUTANG', type: 'piutang_collect', defaultIconKey: 'ic_receivable_collect', isSystemLocked: true),
];

TxCategory findCategoryFallback(String oldName) {
  final exact = kCategories.where((c) => c.name == oldName);
  if (exact.isNotEmpty) return exact.first;
  final lower = oldName.toLowerCase();
  if (lower.contains('penjualan') && lower.contains('ayam')) return kCategories.first;
  if (lower.contains('bahan baku')) return kCategories.firstWhere((c) => c.defaultIconKey == 'ic_raw_food');
  if (lower.contains('listrik')) return kCategories.firstWhere((c) => c.defaultIconKey == 'ic_bill_electricity');
  if (lower.contains('bensin') || lower.contains('ojek')) return kCategories.firstWhere((c) => c.defaultIconKey == 'ic_fuel_bbm');
  if (lower.contains('transfer')) return kCategories.firstWhere((c) => c.defaultIconKey == 'ic_transfer_out');
  return kCategories.first;
}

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
      return 'Modal Disetor';
    case 'equity_out':
      return 'Prive Owner';
    case 'hutang':
      return 'Hutang Baru';
    case 'hutang_pay':
      return 'Bayar Hutang';
    case 'piutang':
      return 'Piutang Baru';
    case 'piutang_collect':
      return 'Pelunasan Piutang';
    case 'transfer':
      return 'Transfer Antar Dompet';
    default:
      return type;
  }
}

Color typeColor(String type) {
  switch (type) {
    case 'income':
    case 'piutang_collect':
      return kGreen;
    case 'hpp':
    case 'expense':
    case 'hutang_pay':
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

num walletDeltaForType(String type, num amount, {bool isNonCash = false}) {
  if (isNonCash) return 0;
  switch (type) {
    case 'income':
    case 'equity_in':
    case 'hutang':
    case 'piutang_collect':
      return amount;
    case 'hpp':
    case 'expense':
    case 'asset_buy':
    case 'equity_out':
    case 'piutang':
    case 'hutang_pay':
    case 'transfer':
      return -amount;
    default:
      return 0;
  }
}

// ======================= DIALOG KONFIRMASI & LOG =======================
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

// ======================= HALAMAN LOGIN =======================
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

  String _selectedRole = 'owner';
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

    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      final doc = await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).get();

      if (!doc.exists || doc.data() == null) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Akun belum terdaftar atau akses telah dihapus oleh Owner.'), backgroundColor: kRed),
          );
        }
        return;
      }

      final data = doc.data()!;
      final status = (data['status'] ?? 'active').toString();
      final actualRole = (data['role'] ?? 'karyawan').toString();

      if (status != 'active') {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(status == 'pending' ? 'Akun menunggu persetujuan Owner.' : 'Akses akun telah dinonaktifkan.'),
              backgroundColor: status == 'pending' ? kOrange : kRed,
            ),
          );
        }
        return;
      }

      if (actualRole != _selectedRole) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Peran tidak cocok. Akun ini terdaftar sebagai ${actualRole.toUpperCase()}.'), backgroundColor: kRed),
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
        const SnackBar(content: Text('Ketik email Anda dulu di kolom Email.')),
      );
      return;
    }
    final ok = await showActionConfirmDialog(
      context,
      title: 'Kirim Reset Password?',
      message: 'Link reset kata sandi akan dikirim ke:\n$email',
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
                  Image.asset(
                    'assets/logo.png',
                    width: 68,
                    height: 68,
                    errorBuilder: (_, __, ___) => const Icon(Icons.account_balance_wallet, size: 52, color: kGold),
                  ),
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
                        'Akun Kepala Toko & Karyawan didaftarkan oleh Owner usaha Anda.',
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
                        _isRegisterMode ? 'Sudah punya akun Owner? Masuk' : 'Owner baru? Daftar Usaha Baru',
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
      final doc = await FirebaseFirestore.instance.collection('users').doc(widget.user.uid).get();
      if (doc.exists && doc.data() != null) {
        final d = doc.data()!;
        if ((d['status'] ?? 'active').toString() != 'active') {
          await FirebaseAuth.instance.signOut();
          return;
        }
        _role = (d['role'] ?? 'karyawan').toString().toLowerCase();
        _userName = (d['name'] ?? widget.user.email ?? 'Pengguna').toString();
        _storeId = (d['storeId'] ?? 'store_${widget.user.uid}').toString();
        _storeName = (d['storeName'] ?? 'GOLD SARO').toString();
      } else {
        await FirebaseAuth.instance.signOut();
        return;
      }
    } catch (_) {
      _userName = widget.user.email ?? 'Pengguna';
      _storeId = 'store_${widget.user.uid}';
    }

    if (mounted) setState(() => _profileLoaded = true);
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
                Expanded(child: Text('${data['message']} (${data['actorName']})', style: const TextStyle(color: Colors.white))),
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

// ======================= 1. BERANDA (SALDO KAS DARI DOMPET INCLUDE-IN-TOTAL) =======================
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
        stream: FirebaseFirestore.instance.collection('wallets').where('storeId', isEqualTo: storeId).snapshots(),
        builder: (context, walletSnap) {
          num saldoKasDompet = 0;
          if (walletSnap.hasData) {
            for (final w in walletSnap.data!.docs) {
              final wd = w.data();
              if ((wd['includeInTotal'] ?? true) == true) {
                saldoKasDompet += (wd['balance'] ?? 0) as num;
              }
            }
          }

          return StreamBuilder<FsSnapshot>(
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
                    child: Text('Gagal memuat data: ${snap.error}', style: const TextStyle(color: kRed), textAlign: TextAlign.center),
                  ),
                );
              }
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: kGold));
              }

              final docs = snap.data?.docs ?? [];
              num omzet = 0, hpp = 0, beban = 0;

              for (final doc in docs) {
                final d = doc.data();
                if ((d['status'] ?? 'verified') == 'void') continue;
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
                }
              }

              final labaBersih = omzet - hpp - beban;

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
                        const Text('SALDO KAS FISIK & BANK', style: TextStyle(color: kTextMuted, fontSize: 12, letterSpacing: 1)),
                        const SizedBox(height: 6),
                        Text(formatRupiah(saldoKasDompet), style: const TextStyle(color: kGold, fontSize: 28, fontWeight: FontWeight.bold)),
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
                      child: const Text('Belum ada transaksi. Tekan "+ Transaksi" untuk mulai mencatat.', textAlign: TextAlign.center, style: TextStyle(color: kTextMuted)),
                    )
                  else
                    ...docs.map((doc) {
                      final d = doc.data();
                      final status = (d['status'] ?? 'verified').toString();
                      final isVoid = status == 'void';
                      final isLocked = (d['isLocked'] ?? false) == true;
                      final isNonCash = (d['isNonCash'] ?? false) == true;
                      final type = (d['type'] ?? 'expense').toString();
                      final title = (d['category'] ?? 'Transaksi').toString();
                      final note = (d['note'] ?? '').toString();
                      final amount = (d['amount'] ?? 0) as num;
                      final walletName = (d['walletName'] ?? '').toString();
                      final toWalletName = (d['toWalletName'] ?? '').toString();
                      final createdByName = (d['createdByName'] ?? '').toString();
                      final canEdit = role == 'owner' || (role == 'kepala_toko' && !isLocked && !isVoid);
                      final canDelete = role == 'owner';

                      final walletInfo = type == 'transfer' && toWalletName.isNotEmpty
                          ? '$walletName -> $toWalletName'
                          : walletName;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Opacity(
                          opacity: isVoid ? 0.5 : 1.0,
                          child: ListTile(
                            leading: buildAppIcon(d['iconKey']),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      decoration: isVoid ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                ),
                                if (isLocked) const Icon(Icons.lock, size: 15, color: kGold),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${typeLabel(type)}${isNonCash ? ' [NON-KAS]' : ''}${walletInfo.isNotEmpty ? ' • $walletInfo' : ''}${note.isNotEmpty ? '\n$note' : ''}\nOleh: $createdByName • Status: ${status.toUpperCase()}',
                                  style: const TextStyle(color: kTextMuted, fontSize: 12),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${type == 'income' || type == 'equity_in' || type == 'hutang' || type == 'piutang_collect' ? '+' : type == 'transfer' ? '⇄' : '-'}${formatRupiah(amount)}',
                                  style: TextStyle(color: isVoid ? kTextMuted : typeColor(type), fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (canEdit)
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
                                    if (canDelete) ...[
                                      const SizedBox(width: 10),
                                      InkWell(
                                        child: const Icon(Icons.delete_outline, size: 18, color: kRed),
                                        onTap: () async {
                                          final ok = await showDeleteConfirmDialog(context, 'Hapus Transaksi (Owner)', '$title - ${formatRupiah(amount)}');
                                          if (!ok) return;
                                          final db = FirebaseFirestore.instance;
                                          final batch = db.batch();
                                          final wId = (d['walletId'] ?? '').toString();
                                          final toWId = (d['toWalletId'] ?? '').toString();
                                          if (!isVoid && wId.isNotEmpty) {
                                            final delta = walletDeltaForType(type, amount, isNonCash: isNonCash) * -1;
                                            if (delta != 0) {
                                              batch.update(db.collection('wallets').doc(wId), {'balance': FieldValue.increment(delta)});
                                            }
                                            if (type == 'transfer' && toWId.isNotEmpty) {
                                              batch.update(db.collection('wallets').doc(toWId), {'balance': FieldValue.increment(-amount)});
                                            }
                                          }
                                          batch.delete(db.collection('transactions').doc(doc.id));
                                          await batch.commit();
                                          await recordActivityLog(
                                            storeId: storeId,
                                            action: 'delete',
                                            message: 'Menghapus transaksi $title (${formatRupiah(amount)})',
                                            actorName: userName,
                                          );
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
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

// ======================= 2. HALAMAN DOMPET =======================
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
      message: 'Akan membuat 4 contoh dompet bawaan (Tabungan Rekening, Tunai Kasir, Aset & Modal, Cadangan).',
      confirmText: 'Buat Sekarang',
    );
    if (!ok) return;

    final col = FirebaseFirestore.instance.collection('wallets');
    final examples = [
      {'storeId': storeId, 'name': 'Tabungan Rekening', 'balance': 0, 'includeInTotal': true, 'iconKey': 'ic_bank_account', 'notify': true},
      {'storeId': storeId, 'name': 'Tunai (Kasir)', 'balance': 0, 'includeInTotal': true, 'iconKey': 'ic_wallet_cash', 'notify': true},
      {'storeId': storeId, 'name': 'Aset & Modal', 'balance': 0, 'includeInTotal': false, 'iconKey': 'ic_fixed_asset', 'notify': false},
      {'storeId': storeId, 'name': 'Cadangan Usaha', 'balance': 0, 'includeInTotal': false, 'iconKey': 'ic_piggy_reserve', 'notify': false},
    ];
    for (final e in examples) {
      await col.add(e);
    }
    await recordActivityLog(storeId: storeId, action: 'create', message: 'Memuat dompet bawaan', actorName: userName);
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
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}', style: const TextStyle(color: kRed)));
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: kGold));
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
              const Text('Masukkan dalam Total Kas', style: TextStyle(color: kTextMuted, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...included.map((doc) => _walletTile(context, doc)),
              const SizedBox(height: 20),
              const Text('Kecualikan dari Total Kas', style: TextStyle(color: kTextMuted, fontWeight: FontWeight.bold)),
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
    final name = (d['name'] ?? 'Dompet').toString();
    final balance = (d['balance'] ?? 0) as num;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: buildAppIcon(d['iconKey']),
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
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hanya Owner yang dapat menghapus dompet.')));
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
  String _iconKey = 'ic_wallet_cash';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final d = widget.existingData!;
      _nameCtrl.text = (d['name'] ?? '').toString();
      _balCtrl.text = formatAngka((d['balance'] ?? 0) as num);
      _includeInTotal = (d['includeInTotal'] ?? true) == true;
      _notify = (d['notify'] ?? true) == true;
      _iconKey = (d['iconKey'] ?? 'ic_wallet_cash').toString();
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
          ? 'Buat dompet "$name" dengan saldo awal ${formatRupiah(bal)}?'
          : 'Simpan perubahan pada dompet "$name"?',
      confirmText: isNew ? 'Simpan Dompet' : 'Simpan Perubahan',
    );
    if (!ok) return;

    setState(() => _saving = true);
    final db = FirebaseFirestore.instance;
    final payload = {
      'storeId': widget.storeId,
      'name': name,
      'balance': bal,
      'includeInTotal': _includeInTotal,
      'notify': _notify,
      'iconKey': _iconKey,
    };

    if (isNew) {
      final batch = db.batch();
      final walletRef = db.collection('wallets').doc();
      batch.set(walletRef, payload);
      if (bal > 0) {
        final txRef = db.collection('transactions').doc();
        batch.set(txRef, {
          'storeId': widget.storeId,
          'category': 'Modal Disetor / Saldo Awal',
          'type': 'equity_in',
          'iconKey': 'ic_capital_setor',
          'amount': bal,
          'note': 'Saldo awal dompet $name',
          'walletId': walletRef.id,
          'walletName': name,
          'toWalletId': '',
          'toWalletName': '',
          'transferPairId': '',
          'status': 'verified',
          'isLocked': false,
          'isNonCash': false,
          'createdBy': FirebaseAuth.instance.currentUser?.uid ?? '',
          'createdByName': widget.userName,
          'date': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      await recordActivityLog(storeId: widget.storeId, action: 'create', message: 'Menambah dompet: $name', actorName: widget.userName);
    } else {
      await db.collection('wallets').doc(widget.docId).update(payload);
      await recordActivityLog(storeId: widget.storeId, action: 'update', message: 'Mengubah dompet: $name', actorName: widget.userName);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final basicIcons = kIconOptions.where((i) => i.tab == 'dasar').toList();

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
            decoration: const InputDecoration(labelText: 'Saldo Awal (Rp)', prefixText: 'Rp ', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            title: const Text('Masukkan dalam Total Kas'),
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
          const Text('Pilih Ikon Dompet (Grid 5 Kolom):', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 10, crossAxisSpacing: 8, childAspectRatio: 0.78),
            itemCount: basicIcons.length,
            itemBuilder: (_, idx) {
              final opt = basicIcons[idx];
              final selected = opt.key == _iconKey;
              return GestureDetector(
                onTap: () => setState(() => _iconKey = opt.key),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    buildAppIcon(opt.key, radius: 22, selected: selected),
                    const SizedBox(height: 4),
                    Text(opt.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: selected ? kGold : kTextMuted)),
                  ],
                ),
              );
            },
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

// ======================= FORM TAMBAH / EDIT TRANSAKSI (3 TAB + 50 IKON + WRITEBATCH) =======================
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
  String _selectedTab = 'PENGELUARAN';
  TxCategory _selectedCategory = kCategories.firstWhere((c) => c.tab == 'PENGELUARAN');
  String _selectedIconKey = 'ic_raw_food';
  String _iconPickerTab = 'dasar';
  String _walletId = '';
  String _walletName = 'Tunai (Kasir)';
  String _toWalletId = '';
  String _toWalletName = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final d = widget.existingData!;
      final initAmt = (d['amount'] ?? 0) as num;
      _amountCtrl.text = initAmt > 0 ? formatAngka(initAmt) : '';
      _noteCtrl.text = (d['note'] ?? '').toString();
      _walletId = (d['walletId'] ?? '').toString();
      _walletName = (d['walletName'] ?? 'Tunai (Kasir)').toString();
      _toWalletId = (d['toWalletId'] ?? '').toString();
      _toWalletName = (d['toWalletName'] ?? '').toString();
      final matched = findCategoryFallback((d['category'] ?? '').toString());
      _selectedCategory = matched;
      _selectedTab = matched.tab;
      _selectedIconKey = (d['iconKey'] ?? matched.defaultIconKey).toString();
    } else {
      _selectedIconKey = _selectedCategory.defaultIconKey;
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

    // Validasi 2 lapis: ikon sistem tidak boleh di-override ke kategori biasa
    final finalIconKey = _selectedCategory.isSystemLocked
        ? _selectedCategory.defaultIconKey
        : (isSystemLockedIcon(_selectedIconKey) ? _selectedCategory.defaultIconKey : _selectedIconKey);

    final isNew = widget.docId == null;
    final ok = await showActionConfirmDialog(
      context,
      title: isNew ? 'Konfirmasi Simpan Transaksi' : 'Konfirmasi Ubah Transaksi',
      message: '${_selectedCategory.name}\nNominal: ${formatRupiah(amt)}\nDompet: $_walletName',
      confirmText: isNew ? 'Simpan' : 'Simpan Perubahan',
    );
    if (!ok) return;

    setState(() => _saving = true);
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    final isTransfer = _selectedCategory.type == 'transfer';
    final transferPairId = isTransfer ? db.collection('transactions').doc().id : '';
    final status = (widget.role == 'owner') ? 'verified' : 'pending_owner';

    final payload = {
      'storeId': widget.storeId,
      'category': _selectedCategory.name,
      'type': _selectedCategory.type,
      'iconKey': finalIconKey,
      'amount': amt,
      'note': _noteCtrl.text.trim(),
      'walletId': _walletId,
      'walletName': _walletName,
      'toWalletId': isTransfer ? _toWalletId : '',
      'toWalletName': isTransfer ? _toWalletName : '',
      'transferPairId': transferPairId,
      'status': isNew ? status : (widget.existingData?['status'] ?? status),
      'isLocked': false,
      'isNonCash': _selectedCategory.isNonCash,
      'createdBy': FirebaseAuth.instance.currentUser?.uid ?? '',
      'createdByName': widget.userName,
      'date': widget.existingData?['date'] ?? FieldValue.serverTimestamp(),
    };

    try {
      if (isNew) {
        final newTxRef = db.collection('transactions').doc();
        batch.set(newTxRef, payload);
        if (_walletId.isNotEmpty) {
          final delta = walletDeltaForType(_selectedCategory.type, amt, isNonCash: _selectedCategory.isNonCash);
          if (delta != 0) {
            batch.update(db.collection('wallets').doc(_walletId), {'balance': FieldValue.increment(delta)});
          }
          if (isTransfer && _toWalletId.isNotEmpty) {
            batch.update(db.collection('wallets').doc(_toWalletId), {'balance': FieldValue.increment(amt)});
          }
        }
        await batch.commit();
        await recordActivityLog(
          storeId: widget.storeId,
          action: (_selectedCategory.type == 'income' || _selectedCategory.type == 'equity_in') ? 'in' : 'out',
          message: '${_selectedCategory.name}: ${formatRupiah(amt)}',
          actorName: widget.userName,
        );
      } else {
        final old = widget.existingData!;
        final oldWalletId = (old['walletId'] ?? '').toString();
        final oldToWalletId = (old['toWalletId'] ?? '').toString();
        final oldType = (old['type'] ?? '').toString();
        final oldAmt = (old['amount'] ?? 0) as num;
        final oldNonCash = (old['isNonCash'] ?? false) == true;

        if (oldWalletId.isNotEmpty) {
          final revDelta = walletDeltaForType(oldType, oldAmt, isNonCash: oldNonCash) * -1;
          if (revDelta != 0) {
            batch.update(db.collection('wallets').doc(oldWalletId), {'balance': FieldValue.increment(revDelta)});
          }
          if (oldType == 'transfer' && oldToWalletId.isNotEmpty) {
            batch.update(db.collection('wallets').doc(oldToWalletId), {'balance': FieldValue.increment(-oldAmt)});
          }
        }

        batch.update(db.collection('transactions').doc(widget.docId), payload);

        if (_walletId.isNotEmpty) {
          final newDelta = walletDeltaForType(_selectedCategory.type, amt, isNonCash: _selectedCategory.isNonCash);
          if (newDelta != 0) {
            batch.update(db.collection('wallets').doc(_walletId), {'balance': FieldValue.increment(newDelta)});
          }
          if (isTransfer && _toWalletId.isNotEmpty) {
            batch.update(db.collection('wallets').doc(_toWalletId), {'balance': FieldValue.increment(amt)});
          }
        }
        await batch.commit();
        await recordActivityLog(
          storeId: widget.storeId,
          action: 'update',
          message: 'Edit transaksi ${_selectedCategory.name}: ${formatRupiah(amt)}',
          actorName: widget.userName,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: kRed));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabCategories = kCategories.where((c) => c.tab == _selectedTab).toList();
    final isTransfer = _selectedCategory.type == 'transfer';
    final pickerIcons = kIconOptions.where((i) => i.tab == _iconPickerTab).toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.docId == null ? 'Catat Transaksi' : 'Edit Transaksi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: ['PENGELUARAN', 'PEMASUKAN', 'HUTANG / PIUTANG'].map((t) {
              final sel = _selectedTab == t;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ChoiceChip(
                    label: Text(t, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: sel ? Colors.black : Colors.white)),
                    selected: sel,
                    selectedColor: kGold,
                    backgroundColor: kCardDark,
                    onSelected: (_) {
                      final firstInTab = kCategories.firstWhere((c) => c.tab == t);
                      setState(() {
                        _selectedTab = t;
                        _selectedCategory = firstInTab;
                        _selectedIconKey = firstInTab.defaultIconKey;
                      });
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<TxCategory>(
            value: tabCategories.contains(_selectedCategory) ? _selectedCategory : tabCategories.first,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pilih Kategori (Pohon Akuntansi)', border: OutlineInputBorder()),
            items: tabCategories
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(
                        '${c.parent} -> ${c.name}${c.isSystemLocked ? ' [TERKUNCI]' : ''}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _selectedCategory = v;
                  _selectedIconKey = v.defaultIconKey;
                });
              }
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            decoration: const InputDecoration(labelText: 'Nominal (Rp)', prefixText: 'Rp ', border: OutlineInputBorder()),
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
                    items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text((w.data()['name'] ?? 'Dompet').toString()))).toList(),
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
                      decoration: const InputDecoration(labelText: 'Ke Dompet (Tujuan)', border: OutlineInputBorder()),
                      items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text((w.data()['name'] ?? 'Dompet').toString()))).toList(),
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
          const SizedBox(height: 14),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(labelText: 'Catatan / Detail Menu / Keterangan', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Pilih Ikon (50 Aset):', style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('DASAR (35)', style: TextStyle(fontSize: 10)),
                    selected: _iconPickerTab == 'dasar',
                    selectedColor: kGold,
                    labelStyle: TextStyle(color: _iconPickerTab == 'dasar' ? Colors.black : Colors.white),
                    onSelected: (_) => setState(() => _iconPickerTab = 'dasar'),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('DIDOWNLOAD (15)', style: TextStyle(fontSize: 10)),
                    selected: _iconPickerTab == 'didownload',
                    selectedColor: kGold,
                    labelStyle: TextStyle(color: _iconPickerTab == 'didownload' ? Colors.black : Colors.white),
                    onSelected: (_) => setState(() => _iconPickerTab = 'didownload'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 8, crossAxisSpacing: 6, childAspectRatio: 0.78),
            itemCount: pickerIcons.length,
            itemBuilder: (_, idx) {
              final opt = pickerIcons[idx];
              final selected = opt.key == _selectedIconKey;
              final locked = opt.isSystemLocked && !_selectedCategory.isSystemLocked;
              return GestureDetector(
                onTap: () {
                  if (locked) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ikon sistem terkunci untuk kategori Transfer / Hutang / Piutang.')),
                    );
                    return;
                  }
                  setState(() => _selectedIconKey = opt.key);
                },
                child: Opacity(
                  opacity: locked ? 0.45 : 1.0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        alignment: Alignment.topRight,
                        children: [
                          buildAppIcon(opt.key, radius: 20, selected: selected),
                          if (opt.isSystemLocked) const Icon(Icons.lock, size: 12, color: kGold),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(opt.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: selected ? kGold : kTextMuted)),
                    ],
                  ),
                ),
              );
            },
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

// ======================= 3. LAPORAN (PEMISAHAN LABA/RUGI VS NERACA/KAS) =======================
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
      appBar: AppBar(title: const Text('Laporan Laba/Rugi & Posisi Kas')),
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
                num omzet = 0, hpp = 0, beban = 0;
                num modal = 0, prive = 0, asetBeli = 0, hutang = 0, piutang = 0;
                final Map<String, num> pnlPerCategory = {};

                for (final doc in snap.data!.docs) {
                  final d = doc.data();
                  if ((d['status'] ?? 'verified') == 'void') continue;
                  final ts = d['date'] as Timestamp?;
                  final dt = ts?.toDate() ?? DateTime.now();
                  if (!_inRange(dt)) continue;
                  final amt = (d['amount'] ?? 0) as num;
                  final cat = (d['category'] ?? 'Lainnya').toString();
                  final t = (d['type'] ?? '').toString();

                  if (t == 'income' || t == 'hpp' || t == 'expense') {
                    if (t == 'income') omzet += amt;
                    if (t == 'hpp') hpp += amt;
                    if (t == 'expense') beban += amt;
                    pnlPerCategory[cat] = (pnlPerCategory[cat] ?? 0) + amt;
                  } else if (t == 'asset_buy') {
                    asetBeli += amt;
                  } else if (t == 'equity_in') {
                    modal += amt;
                  } else if (t == 'equity_out') {
                    prive += amt;
                  } else if (t == 'hutang') {
                    hutang += amt;
                  } else if (t == 'hutang_pay') {
                    hutang -= amt;
                  } else if (t == 'piutang') {
                    piutang += amt;
                  } else if (t == 'piutang_collect') {
                    piutang -= amt;
                  }
                }

                final labaKotor = omzet - hpp;
                final labaBersih = labaKotor - beban;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('Laba / Rugi Operasional (SAK EMKM)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kGold)),
                    const SizedBox(height: 6),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _row('Pendapatan / Omzet Murni', omzet, kGreen),
                            _row('HPP (Bahan Baku)', -hpp, kRed),
                            const Divider(),
                            _row('Laba Kotor', labaKotor, labaKotor >= 0 ? kGreen : kRed),
                            _row('Beban Operasional (Termasuk Non-Kas)', -beban, kRed),
                            const Divider(),
                            _row('LABA / RUGI BERSIH', labaBersih, labaBersih >= 0 ? kGold : kRed),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Posisi Modal, Aset & Kewajiban (Non Laba/Rugi)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kGold)),
                    const SizedBox(height: 6),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _row('Pembelian Aset Tetap', asetBeli, kGold),
                            _row('Modal Disetor (Ekuitas)', modal, kGold),
                            _row('Prive Owner', prive, kTextMuted),
                            _row('Sisa Hutang', hutang, kOrange),
                            _row('Sisa Piutang', piutang, kBlue),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Rincian Kategori Laba/Rugi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...pnlPerCategory.entries.map((e) => Card(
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
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Text(formatRupiah(val), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ======================= 4. PENGATURAN =======================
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
              title: const Text('Panduan & Tutorial Akuntansi', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Peta 3 tab, rumus SAK EMKM, matriks role, SOP audit & checklist shift'),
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
              trailing: TextButton(onPressed: () => _pickAudioTone(context), child: const Text('Pilih Nada')),
            ),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(title: const Text('Transaksi Masuk'), value: notifIn, activeColor: kGold, onChanged: (v) { _savePref('notif_in', v); onPrefsChanged(v, notifOut, notifCreate, notifUpdate, notifDelete, customToneName); }),
                SwitchListTile(title: const Text('Transaksi Keluar'), value: notifOut, activeColor: kGold, onChanged: (v) { _savePref('notif_out', v); onPrefsChanged(notifIn, v, notifCreate, notifUpdate, notifDelete, customToneName); }),
                SwitchListTile(title: const Text('Input Data Baru'), value: notifCreate, activeColor: kGold, onChanged: (v) { _savePref('notif_create', v); onPrefsChanged(notifIn, notifOut, v, notifUpdate, notifDelete, customToneName); }),
                SwitchListTile(title: const Text('Perubahan / Edit Data'), value: notifUpdate, activeColor: kGold, onChanged: (v) { _savePref('notif_update', v); onPrefsChanged(notifIn, notifOut, notifCreate, v, notifDelete, customToneName); }),
                SwitchListTile(title: const Text('Penghapusan Data'), value: notifDelete, activeColor: kGold, onChanged: (v) { _savePref('notif_delete', v); onPrefsChanged(notifIn, notifOut, notifCreate, notifUpdate, v, customToneName); }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= PANDUAN AKUNTANSI & SOP LENGKAP =======================
class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panduan & Tutorial Akuntansi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _guideCard(
            '1. Peta Akun 3 Tab (Standar SAK EMKM)',
            '• PEMASUKAN: Penjualan makanan, minuman, pendapatan usaha lain, modal disetor, dan transfer masuk.\n'
            '• PENGELUARAN: HPP & bahan baku, beban SDM, transportasi & jalan (bensin, ojek/kurir, parkir), utilitas (listrik, air, gas, internet, telepon), sewa, penyusutan aset (non-kas), pembelian aset tetap, prive, dan transfer keluar.\n'
            '• HUTANG / PIUTANG: Hutang baru, pembayaran kembali hutang, piutang pelanggan baru, dan penagihan piutang (tidak mengotori omzet maupun laba/rugi).',
          ),
          _guideCard(
            '2. Rumus Laporan Keuangan',
            '• Laba Kotor = Omzet Penjualan − HPP & Bahan Baku.\n'
            '• Laba Bersih = Laba Kotor − Beban Operasional (termasuk Penyusutan Aset Non-Kas).\n'
            '• Saldo Kas Fisik & Bank = Total saldo dompet yang dicentang "Masukkan dalam Total Kas" (tidak terpengaruh transaksi void atau non-kas).',
          ),
          _guideCard(
            '3. Matriks Role & Kontrol Audit',
            '• Owner: Akses penuh, verifikasi transaksi pending_owner, kunci periode (isLocked), dan satu-satunya role yang boleh void/hapus transaksi.\n'
            '• Kepala Toko: Kelola operasional & dompet, boleh menyetujui revisi kecil di bawah Rp 100.000, dilarang void/hapus mandiri atau mengedit transaksi yang dikunci (isLocked).\n'
            '• Karyawan: Mencatat transaksi harian dan hanya melihat transaksi miliknya sendiri.',
          ),
          _guideCard(
            '4. SOP Koreksi, Tutup Buku & Checklist Shift',
            '• Setiap transfer antar dompet wajib menggunakan menu Transfer agar saldo asal dan tujuan berubah secara atomik.\n'
            '• Sebelum tutup shift: cocokkan uang fisik laci kasir dengan saldo dompet Tunai (Kasir) di aplikasi, cek transaksi pending_owner, dan laporkan selisih segera ke Owner.',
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

// ======================= KELOLA TIM =======================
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Isi nama, email, dan password minimal 6 karakter.')));
      return;
    }

    setState(() => _loading = true);
    try {
      final tempApp = await Firebase.initializeApp(
        name: 'tempCreate_${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      final cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(email: email, password: pass);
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
      await recordActivityLog(storeId: widget.storeId, action: 'create', message: 'Mendaftarkan tim: $name', actorName: widget.actorName);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'), backgroundColor: kRed));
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
                children: [
                  TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password Awal',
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
                    decoration: const InputDecoration(labelText: 'Peran', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'kepala_toko', child: Text('Kepala Toko')),
                      DropdownMenuItem(value: 'karyawan', child: Text('Karyawan')),
                    ],
                    onChanged: (v) { if (v != null) setState(() => _role = v); },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _status,
                    decoration: const InputDecoration(labelText: 'Status Awal', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Aktif')),
                      DropdownMenuItem(value: 'pending', child: Text('Menunggu')),
                    ],
                    onChanged: (v) { if (v != null) setState(() => _status = v); },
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
          const SizedBox(height: 16),
          StreamBuilder<FsSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').where('storeId', isEqualTo: widget.storeId).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: kGold));
              return Column(
                children: snap.data!.docs.map((doc) {
                  final d = doc.data();
                  final name = (d['name'] ?? '').toString();
                  final role = (d['role'] ?? 'karyawan').toString().toUpperCase();
                  final status = (d['status'] ?? 'active').toString();
                  return Card(
                    child: ListTile(
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${d['email']} • $role • ${status.toUpperCase()}'),
                      trailing: role == 'OWNER'
                          ? null
                          : PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'delete') {
                                  await FirebaseFirestore.instance.collection('users').doc(doc.id).delete();
                                } else {
                                  await FirebaseFirestore.instance.collection('users').doc(doc.id).update({'status': v});
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'active', child: Text('Aktifkan')),
                                PopupMenuItem(value: 'pending', child: Text('Tahan')),
                                PopupMenuItem(value: 'revoked', child: Text('Cabut Akses', style: TextStyle(color: kOrange))),
                                PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(color: kRed))),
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
