import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:solar_icons/solar_icons.dart';
import 'withdraw_success_screen.dart';
import 'package:intl/intl.dart';
import '../services/wallet_service.dart';
import 'package:animate_do/animate_do.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import 'setup_pin_screen.dart';

class WithdrawInputScreen extends StatefulWidget {
  final double maxBalance;
  // Kita biarkan ini ada agar file Dashboard tidak error, TAPI KITA ABAIKAN ISINYA.
  final List<dynamic> payoutMethods;
  final VoidCallback onBack;

  const WithdrawInputScreen({
    super.key,
    required this.maxBalance,
    required this.payoutMethods,
    required this.onBack,
  });

  @override
  State<WithdrawInputScreen> createState() => _WithdrawInputScreenState();
}

class _WithdrawInputScreenState extends State<WithdrawInputScreen> {
  // -- STATE VARIABLES --
  List<dynamic> payoutMethods = []; // 🔥 Deklarasikan ini
  bool _isSubmitting = false;
  bool _hasPendingWithdrawalAttempt = false;
  final WalletService _walletService = WalletService();
  String inputAmount = "0";
  List<dynamic>? _localBankList;

  String _getBankLogoPath(String bankName) {
    String name = bankName.toLowerCase();
    if (name.contains("bca")) return "assets/banks/bca.png";
    if (name.contains("bri")) return "assets/banks/bri.png";
    if (name.contains("mandiri")) return "assets/banks/mandiri.png";
    if (name.contains("bni")) return "assets/banks/bni.png";
    if (name.contains("cimb")) return "assets/banks/cimb.png";
    if (name.contains("bsi")) return "assets/banks/bsi.png";
    if (name.contains("danamon")) return "assets/banks/danamon.png";
    if (name.contains("permata")) return "assets/banks/permata.png";
    if (name.contains("jago")) return "assets/banks/jago.png";
    if (name.contains("sea")) return "assets/banks/seabank.png";
    if (name.contains("dana")) return "assets/banks/dana.png";
    if (name.contains("ovo")) return "assets/banks/ovo.png";
    if (name.contains("gopay")) return "assets/banks/gopay.png";
    if (name.contains("shopee")) return "assets/banks/shopeepay.png";
    return ""; // Kosong jika tidak ada logo
  }

  // Kita simpan data bank di sini (lokal), bukan pakai widget.payoutMethods lagi
  int? selectedBankId;

  final currencyFormat = NumberFormat.currency(
    locale: 'id',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _fetchBankData();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      payoutMethods = widget.payoutMethods;
    });
  }

  void _validatePinAndWithdraw() async {

    // 1. VALIDASI DASAR (KODE LAMA KAMU)
    final double amount = double.tryParse(inputAmount) ?? 0;
    if (amount < 50000) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Minimal Rp 50.000")));
      return;
    }
    if (amount > widget.maxBalance && !_hasPendingWithdrawalAttempt) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Saldo tidak cukup")));
      return;
    }
    if (selectedBankId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Pilih rekening dulu")));
      return;
    }

    // 2. TAMPILKAN LOADING (Sambil Cek Status PIN)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFC8FF00)),
      ),
    );

    // 3. PANGGIL API CEK PIN
    final hasPin = await _walletService.checkPinStatus();

    // Hindari memakai BuildContext setelah async jika layar sudah ditutup.
    if (!mounted) return;
    Navigator.pop(context); // Tutup Loading

    // 4. TENTUKAN ARAH
    if (hasPin) {
      // A. JIKA SUDAH PUNYA PIN -> Tampilkan Popup Input PIN (KODE LAMA KAMU)
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => _PinInputDialog(
          onPinSuccess: (pin) {
            // Server tetap memverifikasi PIN saat request withdrawal diproses.
            _handleWithdraw(pin);
          },
        ),
      );
    } else {
      // B. JIKA BELUM PUNYA PIN -> Buka Layar Setup PIN (KODE BARU)
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SetupPinScreen(
            onSuccess: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    "PIN Berhasil dibuat! Silakan klik Tarik Dana kembali.",
                  ),
                  backgroundColor: Colors.green,
                ),
              );
            },
          ),
        ),
      );
    }
  }

  // Fungsi untuk mengambil data segar dari API
  void _fetchBankData() async {
    // 1. Set jadi null biar Skeleton muncul
    setState(() {
      _localBankList = null;
    });

    try {
      List<dynamic> freshData = await _walletService.getPayoutMethods();
      final pendingAttempt =
          await _walletService.getPendingWithdrawalAttempt();

      if (mounted) {
        setState(() {
          _localBankList = freshData;

          if (pendingAttempt != null) {
            _hasPendingWithdrawalAttempt = true;
            inputAmount = pendingAttempt['amount']?.toString() ?? '0';
            selectedBankId = int.tryParse(
              pendingAttempt['payout_method_id']?.toString() ?? '',
            );
          } else if (freshData.isNotEmpty) {
            selectedBankId = int.tryParse(freshData[0]['id'].toString());
          }
        });
      }
    } catch (_) {
      if (mounted) {
        // Kalau error, anggap list kosong biar muncul pesan error (atau handling lain)
        setState(() => _localBankList = []);
      }
    }
  }

  // Helper untuk mendapatkan objek bank yang dipilih
  Map<String, dynamic>? get selectedBank {
    if (selectedBankId == null) return null;
    try {
      return _localBankList!.firstWhere(
        (bank) => int.tryParse(bank['id'].toString()) == selectedBankId,
        orElse: () => null,
      );
    } catch (e) {
      return null;
    }
  }

  // -- LOGIC PERHITUNGAN --
  double get rawAmount => double.tryParse(inputAmount) ?? 0;
  double get fee => (rawAmount * 0.10).roundToDouble();
  double get finalAmount => rawAmount - fee;

  // -- INPUT KEYPAD --
  void onKeyTap(String value) {
    if (_hasPendingWithdrawalAttempt) {
      _showSnackBar(
        "Selesaikan pemeriksaan penarikan sebelumnya dengan nominal dan rekening yang sama terlebih dahulu.",
        Colors.orange,
      );
      return;
    }

    setState(() {
      if (inputAmount == "0")
        inputAmount = value == "00" ? "0" : value;
      else if (inputAmount.length < 10)
        inputAmount += value;
    });
  }

  void onBackspace() {
    if (_hasPendingWithdrawalAttempt) {
      _showSnackBar(
        "Nominal dikunci sampai status penarikan sebelumnya terkonfirmasi.",
        Colors.orange,
      );
      return;
    }

    setState(() {
      if (inputAmount.length > 1)
        inputAmount = inputAmount.substring(0, inputAmount.length - 1);
      else
        inputAmount = "0";
    });
  }

  // -- HANDLE WITHDRAW --
  void _handleWithdraw(String pin) async {
    if (_isSubmitting) return;

    if (selectedBankId == null) {
      _showSnackBar("Pilih bank tujuan terlebih dahulu", Colors.orange);
      return;
    }
    if (rawAmount < 50000) {
      _showSnackBar("Minimal penarikan adalah Rp 50.000", Colors.orange);
      return;
    }
    if (rawAmount > widget.maxBalance && !_hasPendingWithdrawalAttempt) {
      _showSnackBar("Saldo Anda tidak mencukupi", Colors.red);
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await _walletService.requestWithdraw(
      amount: inputAmount,
      methodId: selectedBankId!,
      pin: pin,
    );

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _hasPendingWithdrawalAttempt =
          result.status == WithdrawalRequestStatus.uncertain ||
          result.status == WithdrawalRequestStatus.pendingRequestMismatch;
    });

    if (result.isSuccess) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => WithdrawSuccessScreen(
            amount: inputAmount,
            finalAmount: finalAmount.toString(),
            bankName: selectedBank?['bank_name']?.toString() ?? "Bank",
            accountName: selectedBank?['account_name']?.toString() ?? "-",
            accountNumber: selectedBank?['account_number']?.toString() ?? "-",
            withdrawalId: result.withdrawalId,
            withdrawalStatus: result.withdrawalStatus,
            requestedAt: DateTime.now(),
          ),
        ),
      );
    } else {
      final isUncertain =
          result.status == WithdrawalRequestStatus.uncertain ||
          result.status == WithdrawalRequestStatus.pendingRequestMismatch;
      _showSnackBar(
        result.message,
        isUncertain ? Colors.orange : Colors.red,
      );
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const pageBackground = Color(0xFF090A0C);

    return Scaffold(
      backgroundColor: pageBackground,
      body: Stack(
        children: [
          const Positioned.fill(
            child: ColoredBox(color: pageBackground),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 540.h,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0D0D0F),
                    Color(0xFF172207),
                    Color(0xFF202428),
                    Color(0xFF0D0D0F),
                  ],
                  stops: [0.0, 0.38, 0.72, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: -95.h,
            left: -85.w,
            child: Container(
              width: 245.w,
              height: 245.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFC8FF00).withValues(alpha: 0.16),
                    const Color(0xFFC8FF00).withValues(alpha: 0.045),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: -92.h,
            right: -78.w,
            child: Container(
              width: 235.w,
              height: 235.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.12),
                    Colors.white.withValues(alpha: 0.035),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 590.h,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      pageBackground.withValues(alpha: 0.58),
                      pageBackground,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildPremiumHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: 18.w),
                    child: Column(
                      children: [
                        SizedBox(height: 8.h),
                        Text(
                          currencyFormat.format(rawAmount),
                          style: TextStyle(
                            fontSize: 31.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.1,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 7.h),
                        Text(
                          "Saldo Tersedia: ${currencyFormat.format(widget.maxBalance)}",
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w500,
                            color: Colors.white70,
                          ),
                        ),
                        SizedBox(height: 20.h),
                        _localBankList == null
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: CircularProgressIndicator(
                                  color: Color(0xFFC8FF00),
                                ),
                              )
                            : _buildBankInfoCard(),
                        if (rawAmount >= 50000) _buildReceiptBreakdown(),
                        SizedBox(height: 16.h),
                      ],
                    ),
                  ),
                ),
                _buildCompactKeypad(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumHeader() {
    return Container(
      padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 18.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 1. Tombol Back (Masuk dari Kiri)
          FadeInLeft(
            duration: const Duration(milliseconds: 600),
            child: _buildCircleBtn(Icons.arrow_back, widget.onBack),
          ),

          // 2. Judul (Turun dari Atas dengan sedikit delay)
          FadeInDown(
            duration: const Duration(milliseconds: 500),
            delay: const Duration(milliseconds: 200),
            child: Text(
              "Konfirmasi Nominal",
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15.sp,
                color: Colors.white,
              ),
            ),
          ),

          // 3. Tombol Info (Masuk dari Kanan)
          FadeInRight(
            duration: const Duration(milliseconds: 600),
            child: GestureDetector(
              onTap: () => _showWithdrawInfo(context),
              child: Padding(
                padding: EdgeInsets.all(9.w),
                child: Icon(
                  SolarIconsOutline.infoCircle,
                  size: 19.sp,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.055)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 5,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(icon, size: 20.sp, color: Colors.white),
    ),
  );

  /**
   * -- KARTU BANK DENGAN POPUP MENU --
   * Menggantikan DropdownButton agar menu muncul RAPI DI BAWAH kartu,
   * tidak menutupi kartu (floating center) seperti perilaku default.
   */
  Widget _buildBankInfoCard() {
    // -----------------------------------------------------------
    // 1. LOGIKA SKELETON: Kalau data masih NULL, tampilkan Skeleton
    // (Ini menggantikan Spinner yang lama)
    // -----------------------------------------------------------
    if (_localBankList == null) {
      return _buildSkeletonLoading();
    }

    // -----------------------------------------------------------
    // 2. Kalau List KOSONG (Tapi bukan null), baru tampilkan Error
    // -----------------------------------------------------------
    if (_localBankList!.isEmpty) {
      return Container(
        padding: EdgeInsets.all(13.w),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.065),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.14)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                "Data Bank Kosong.\nSilahkan isi data bank terlebih dahulu.",
                style: TextStyle(color: Colors.red[200], fontSize: 11.sp),
              ),
            ),
          ],
        ),
      );
    }

    // -----------------------------------------------------------
    // 3. Render Data Asli (Kalau data sudah ada)
    // -----------------------------------------------------------
    // -----------------------------------------------------------
    // 3. Render Data Asli (Kalau data sudah ada)
    // -----------------------------------------------------------
    Map<String, dynamic>? currentBank;
    try {
      // 🔥 PERBAIKAN: Tambahkan tanda seru (!) setelah _localBankList
      // Artinya: "Gue jamin list ini gak null, jalanin aja!"
      currentBank = _localBankList!.firstWhere(
        (bank) => int.tryParse(bank['id'].toString()) == selectedBankId,
        orElse: () => _localBankList![0],
      );
    } catch (e) {
      currentBank = _localBankList![0];
    }

    // Ambil Logo (Pastikan fungsi _getBankLogoPath kamu ada di file ini)
    String mainLogoPath = _getBankLogoPath(currentBank?['bank_name'] ?? "");

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 13.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.085),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          // --- LOGO BANK ---
          Container(
            width: 44.w,
            height: 30.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: mainLogoPath.isNotEmpty
                ? Image.asset(mainLogoPath, fit: BoxFit.contain)
                : Icon(SolarIconsBold.wallet, color: Colors.grey, size: 24.sp),
          ),

          SizedBox(width: 14.w),

          // --- INFO TEXT ---
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  currentBank?['bank_name'] ?? "-",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12.sp,
                    color: Colors.white,
                  ),
                ),
                Text(
                  "${currentBank?['account_number']} - ${currentBank?['account_name']}",
                  style: TextStyle(
                    fontSize: 10.sp,
                    color: Colors.grey[400],
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // --- ICON VERIFIED ---
          Icon(
            SolarIconsBold.verifiedCheck,
            color: const Color.fromARGB(255, 0, 81, 255),
            size: 20.sp,
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptBreakdown() {
    return FadeInDown(
      from: 10,
      duration: const Duration(milliseconds: 800),
      delay: const Duration(milliseconds: 300),
      child: Container(
        margin: EdgeInsets.only(top: 10.h),
        padding: EdgeInsets.all(13.w),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.045),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.075),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Admin Fee (10%)",
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  currencyFormat.format(fee),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
            const Icon(
              SolarIconsOutline.arrowRight,
              color: Color(0xFFC8FF00),
              size: 18,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "Dana Diterima",
                  style: TextStyle(
                    color: const Color(0xFFC8FF00),
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  currencyFormat.format(finalAmount),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.sp,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactKeypad() {
    double systemPadding = MediaQuery.of(context).padding.bottom;
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      child: Container(
        padding: EdgeInsets.fromLTRB(22.w, 10.h, 22.w, systemPadding + 8.h),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.045),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.075),
              width: 0.8,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _keyRow(["1", "2", "3"]),
            SizedBox(height: 6.h),
            _keyRow(["4", "5", "6"]),
            SizedBox(height: 6.h),
            _keyRow(["7", "8", "9"]),
            SizedBox(height: 6.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _keyBtn("00", isText: true),
                _keyBtn("0", isText: true),
                GestureDetector(
                  onTap: onBackspace,
                  child: Container(
                    width: 66.w,
                    height: 34.h,
                    color: Colors.transparent,
                    child: Icon(SolarIconsOutline.backspace, size: 20.sp, color: Colors.white70),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            _buildWithdrawActionBtn(),
          ],
        ),
      ),
    );
  }

  Widget _buildWithdrawActionBtn() => GestureDetector(
    onTap: _isSubmitting ? null : _validatePinAndWithdraw,
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 12.h),
      decoration: BoxDecoration(
        color: _isSubmitting ? Colors.grey[400] : const Color(0xFFC8FF00),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: _isSubmitting
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 5,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Center(
        child: _isSubmitting
            ? SizedBox(
                height: 20.h,
                width: 20.h,
                child: const CircularProgressIndicator(
                  color: Colors.black,
                  strokeWidth: 3,
                ),
              )
            : Text(
                "WITHDRAWAL",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.sp,
                  letterSpacing: 0.35,
                ),
              ),
      ),
    ),
  );

  Widget _keyRow(List<String> keys) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: keys.map((k) => _keyBtn(k)).toList(),
  );
  Widget _keyBtn(String v, {bool isText = true}) => GestureDetector(
    onTap: () => onKeyTap(v),
    child: Container(
      width: 66.w,
      height: 34.h,
      color: Colors.transparent,
      child: Center(
        child: Text(
          v,
          style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    ),
  );
}

// --- TARUH DI PALING BAWAH FILE (DI LUAR CLASS UTAMA) ---

class _PinInputDialog extends StatefulWidget {
  final ValueChanged<String> onPinSuccess;
  const _PinInputDialog({required this.onPinSuccess});

  @override
  State<_PinInputDialog> createState() => _PinInputDialogState();
}

class _PinInputDialogState extends State<_PinInputDialog> {
  final TextEditingController _pinController = TextEditingController();
  bool isChecking = false;
  String? errorText;
  String _currentPin = ""; // Untuk update UI kotak-kotak

  Future<void> _validatePin() async {
    if (_pinController.text.length < 6) return;

    setState(() {
      isChecking = true;
      errorText = null;
    });

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      // Validasi ke Server
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/wallet/validate-pin'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: {'pin': _pinController.text},
      );

      if (response.statusCode == 200) {
        if (mounted) {
          final verifiedPin = _pinController.text;
          Navigator.pop(context); // Tutup Popup
          widget.onPinSuccess(verifiedPin); // Lanjut Withdraw dengan PIN
        }
      } else {
        setState(() {
          errorText = "PIN Salah! Coba lagi.";
          _pinController.clear(); // Clear input biar user ngetik ulang
          _currentPin = "";
        });
      }
    } catch (e) {
      setState(() => errorText = "Gagal koneksi server.");
    } finally {
      if (mounted) setState(() => isChecking = false);
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Gunakan Dialog transparan agar kita bisa custom bentuknya
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 24.h),
      child: ZoomIn(
        duration: const Duration(milliseconds: 300),
        child: Container(
          width: 300.w,
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 17.h),
          decoration: BoxDecoration(
            color: const Color(0xFF171B1E),
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.09),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.42),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: const Color(0xFFC8FF00).withValues(alpha: 0.035),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // --- ICON GEMBOK ---
              Container(
                padding: EdgeInsets.all(9.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFC8FF00).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  SolarIconsOutline.lockPassword,
                  color: const Color(0xFFC8FF00),
                  size: 20.sp,
                ),
              ),
              SizedBox(height: 10.h),

              // --- TITLE ---
              Text(
                "Verifikasi PIN",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15.sp,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                "Demi keamanan, masukkan 6 digit PIN kamu.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[400], fontSize: 10.sp),
              ),
              SizedBox(height: 17.h),

              // --- PIN INPUT AREA (STACK TRICK) ---
              Stack(
                alignment: Alignment.center,
                children: [
                  // 1. Invisible TextField (Buat nangkep keyboard)
                  TextField(
                    controller: _pinController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(
                      counterText: "",
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    showCursor: false,
                    enableSuggestions: false,
                    autocorrect: false,
                    onChanged: (val) {
                      setState(() {
                        _currentPin = val;
                        // Hapus error kalau user mulai ngetik lagi
                        if (val.isNotEmpty) errorText = null;
                      });
                      if (val.length == 6) _validatePin();
                    },
                  ),

                  // 2. Visual Boxes (Tampilan Keren)
                  // Kita abaikan sentuhan di sini biar tembus ke TextField
                  IgnorePointer(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (index) {
                        bool isFilled = index < _currentPin.length;
                        bool isFocused = index == _currentPin.length;

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 36.w,
                          height: 44.h,
                          decoration: BoxDecoration(
                            color: isFilled
                                ? const Color(0xFFC8FF00) // Warna Box Terisi
                                : Colors.black, // Warna Box Kosong
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(
                              // Logic Border: Kalau fokus nyala neon, kalau isi hijau, kalau kosong abu
                              color: isFocused
                                  ? const Color(0xFFC8FF00)
                                  : (isFilled
                                        ? const Color(0xFFC8FF00)
                                        : Colors.grey[800]!),
                              width: isFocused ? 2 : 1,
                            ),
                            boxShadow: isFocused
                                ? [
                                    BoxShadow(
                                      color: const Color(
                                        0xFFC8FF00,
                                      ).withOpacity(0.4),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: isFilled
                                ? Container(
                                    // Titik Hitam di tengah
                                    width: 8.w,
                                    height: 8.w,
                                    decoration: const BoxDecoration(
                                      color: Colors.black,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                : null,
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),

              // --- ERROR TEXT ---
              if (errorText != null) ...[
                SizedBox(height: 16.h),
                FadeInUp(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    errorText!,
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              SizedBox(height: 14.h),

              // --- LOADING / CANCEL ---
              if (isChecking)
                const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFFC8FF00),
                  ),
                )
              else
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[400],
                    textStyle: TextStyle(fontSize: 10.5.sp),
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
                    minimumSize: Size(0, 30.h),
                  ),
                  child: const Text("Batalkan"),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- MODAL INFO PENARIKAN ---
void _showWithdrawInfo(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF171B1E),
    elevation: 16,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 0.8),
    ),
    builder: (context) {
      return FadeInUp(
        duration: const Duration(milliseconds: 600), // Durasi animasi
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min, // Tinggi menyesuaikan isi
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Modal
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey[700],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              Row(
                children: [
                  Icon(
                    SolarIconsOutline.infoCircle,
                    color: const Color(0xFFC8FF00),
                    size: 20.sp,
                  ),
                  SizedBox(width: 9.w),
                  Text(
                    "Info Penarikan",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              Divider(color: Colors.grey[800]),
              SizedBox(height: 14.h),

              // Poin-poin Informasi
              _buildInfoItem("1", "Minimal penarikan saldo adalah Rp 50.000."),
              _buildInfoItem("2", "Pastikan Nama & Nomor Rekening sesuai."),
              _buildInfoItem(
                "3",
                "Proses transfer biasanya instan (Realtime).",
              ),
              _buildInfoItem(
                "4",
                "Jika gagal, saldo akan otomatis dikembalikan.",
              ),

              SizedBox(height: 18.h),

              // Tombol Tutup
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC8FF00),
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    "Saya Mengerti",
                    style: TextStyle(
                      color: const Color.fromARGB(255, 43, 43, 43),
                      fontWeight: FontWeight.bold,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// Helper kecil untuk item info
Widget _buildInfoItem(String number, String text) {
  return Padding(
    padding: EdgeInsets.only(bottom: 9.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(5.w),
          decoration: BoxDecoration(
            color: const Color(0xFFC8FF00).withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              color: const Color(0xFFC8FF00),
              fontWeight: FontWeight.bold,
              fontSize: 9.sp,
            ),
          ),
        ),
        SizedBox(width: 9.w),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.grey[300],
              fontSize: 11.sp,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

// 🔥 WIDGET BARU: SKELETON LOADING (Pulse Effect)
Widget _buildSkeletonLoading() {
  return Pulse(
    infinite: true, // Berdenyut terus
    duration: const Duration(milliseconds: 1000),
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04), // Transparan mengikuti tema
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          // Kotak Logo Abu-abu
          Container(
            width: 50.w,
            height: 34.h,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris Text Panjang (Judul)
                Container(
                  width: 100.w,
                  height: 12.h,
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                SizedBox(height: 8.h),
                // Baris Text Pendek (Sub-judul)
                Container(
                  width: 150.w,
                  height: 10.h,
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
