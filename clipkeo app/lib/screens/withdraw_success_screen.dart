import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import 'main_screen.dart';

class WithdrawSuccessScreen extends StatefulWidget {
  final String amount;
  final String finalAmount;
  final String bankName;
  final String accountName;
  final String accountNumber;
  final int? withdrawalId;
  final String? withdrawalStatus;
  final DateTime? requestedAt;

  const WithdrawSuccessScreen({
    super.key,
    required this.amount,
    required this.finalAmount,
    required this.bankName,
    this.accountName = '-',
    this.accountNumber = '-',
    this.withdrawalId,
    this.withdrawalStatus,
    this.requestedAt,
  });

  @override
  State<WithdrawSuccessScreen> createState() => _WithdrawSuccessScreenState();
}

class _WithdrawSuccessScreenState extends State<WithdrawSuccessScreen>
    with SingleTickerProviderStateMixin {
  static const Color _background = Color(0xFF090A0C);
  static const Color _surface = Color(0xFF15191C);
  static const Color _neon = Color(0xFFC8FF00);

  late final AnimationController _entryController;
  late final Animation<double> _entryScale;
  late final Animation<double> _entryFade;

  bool _showAccountNumber = false;

  final NumberFormat _currency = NumberFormat.currency(
    locale: 'id',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _entryScale = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutBack,
    );
    _entryFade = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );
    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  double _amountValue(String value) {
    final normalized = value
        .replaceAll(RegExp(r'[^0-9,.-]'), '')
        .replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0;
  }

  String _formatCurrency(String value) => _currency.format(_amountValue(value));

  double get _adminFee {
    final gross = _amountValue(widget.amount);
    final net = _amountValue(widget.finalAmount);
    return (gross - net).clamp(0, gross).toDouble();
  }

  String get _adminFeeText => _currency.format(_adminFee);

  String? get _withdrawalCode {
    final id = widget.withdrawalId;
    if (id == null) return null;
    return 'WD-' + id.toString().padLeft(8, '0');
  }

  bool get _isRejected => widget.withdrawalStatus == 'rejected';
  bool get _isCompleted => widget.withdrawalStatus == 'completed';
  bool get _isProcessing => widget.withdrawalStatus == 'processing';

  Color get _statusColor {
    if (_isRejected) return const Color(0xFFFF626B);
    if (_isProcessing) return const Color(0xFF75CFFF);
    return _neon;
  }

  IconData get _statusIcon {
    if (_isRejected) return Icons.error_outline_rounded;
    if (_isProcessing) return Icons.sync_rounded;
    if (_isCompleted) return Icons.check_circle_rounded;
    return Icons.hourglass_top_rounded;
  }

  String get _statusTitle {
    if (_isRejected) return 'Penarikan Ditolak';
    if (_isCompleted) return 'Penarikan Berhasil';
    if (_isProcessing) return 'Penarikan Diproses';
    return 'Permintaan Penarikan Diterima';
  }

  String get _statusLabel {
    if (_isRejected) return 'DITOLAK';
    if (_isCompleted) return 'BERHASIL';
    if (_isProcessing) return 'SEDANG DIPROSES';
    return 'MENUNGGU PERSETUJUAN';
  }

  String get _statusDescription {
    final netAmount = _formatCurrency(widget.finalAmount);
    if (_isRejected) {
      return 'Permintaan penarikan belum dapat diproses. Periksa riwayat transaksi dan saldo Anda untuk melihat informasi lebih lanjut.';
    }
    if (_isCompleted) {
      return 'Penarikan sebesar $netAmount telah berhasil diselesaikan.';
    }
    if (_isProcessing) {
      return 'Permintaan penarikan sebesar $netAmount sedang diproses oleh penyedia pembayaran.';
    }
    return 'Permintaan penarikan sebesar $netAmount sudah tercatat dan menunggu persetujuan Admin. Dana belum dikirim ke rekening.';
  }

  String get _requestedAtText {
    final date = widget.requestedAt ?? DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return date.day.toString().padLeft(2, '0') +
        ' ' +
        months[date.month - 1] +
        ' ' +
        date.year.toString() +
        ' • ' +
        date.hour.toString().padLeft(2, '0') +
        ':' +
        date.minute.toString().padLeft(2, '0');
  }

  String get _displayAccountNumber {
    final account = widget.accountNumber.trim();
    if (account.isEmpty || account == '-') return '-';
    if (_showAccountNumber) return account;
    if (account.length <= 4) return '••••';
    return '•••• •••• ' + account.substring(account.length - 4);
  }

  Future<void> _copyText(String value, String successMessage) async {
    if (value.trim().isEmpty || value == '-') return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          successMessage,
          style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w500),
        ),
        backgroundColor: const Color(0xFF202528),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    );
  }

  void _goToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          const Positioned.fill(
            child: ColoredBox(color: _background),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 500.h,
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
                    _neon.withValues(alpha: 0.15),
                    _neon.withValues(alpha: 0.045),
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
                    Colors.white.withValues(alpha: 0.11),
                    Colors.white.withValues(alpha: 0.03),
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
            height: 420.h,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      _background.withValues(alpha: 0.58),
                      _background,
                    ],
                    stops: const [0.0, 0.58, 1.0],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(18.w, 5.h, 18.w, 16.h),
                    child: Column(
                      children: [
                        _buildAnimatedStatusIcon(),
                        SizedBox(height: 15.h),
                        Text(
                          _statusTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        SizedBox(height: 7.h),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8.w),
                          child: Text(
                            _statusDescription,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.sp,
                              height: 1.55,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        SizedBox(height: 17.h),
                        _buildStatusCard(),
                        SizedBox(height: 11.h),
                        _buildTransactionCard(),
                        SizedBox(height: 12.h),
                        Text(
                          'Simpan kode penarikan ini sebagai referensi jika Anda menghubungi tim bantuan Clipkeo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 9.5.sp,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildBottomActions(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 7.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 7.w,
            height: 7.w,
            decoration: const BoxDecoration(
              color: _neon,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            'CLIPKEO',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.8,
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            '•  RINCIAN PENARIKAN',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 9.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedStatusIcon() {
    return FadeTransition(
      opacity: _entryFade,
      child: ScaleTransition(
        scale: _entryScale,
        child: SizedBox(
          width: 104.w,
          height: 104.w,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 104.w,
                height: 104.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _statusColor.withValues(alpha: 0.10),
                  border: Border.all(
                    color: _statusColor.withValues(alpha: 0.25),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _statusColor.withValues(alpha: 0.10),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              Container(
                width: 76.w,
                height: 76.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _statusColor,
                  boxShadow: [
                    BoxShadow(
                      color: _statusColor.withValues(alpha: 0.22),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Icon(
                  _statusIcon,
                  color: _isRejected ? Colors.white : Colors.black,
                  size: 34.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.075),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11.r),
            ),
            child: Icon(
              _statusIcon,
              color: _statusColor,
              size: 19.sp,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STATUS TRANSAKSI',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 8.5.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  _statusLabel,
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.35,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.verified_user_outlined,
            color: Colors.white38,
            size: 17.sp,
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard() {
    final code = _withdrawalCode;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isCompleted ? 'DANA DITERIMA' : 'RINGKASAN PENARIKAN',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            _formatCurrency(widget.finalAmount),
            style: TextStyle(
              color: _neon,
              fontSize: 21.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            'Dana bersih setelah biaya admin',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 9.5.sp,
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 13.h),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.075)),
          SizedBox(height: 13.h),
          Text(
            'DETAIL PENERIMA',
            style: TextStyle(
              color: _neon,
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          SizedBox(height: 12.h),
          _detailRow('Nama Penerima', widget.accountName),
          _detailRow('Bank Tujuan', widget.bankName),
          _detailRow(
            'Nomor Rekening',
            _displayAccountNumber,
            trailing: IconButton(
              onPressed: () => setState(
                () => _showAccountNumber = !_showAccountNumber,
              ),
              padding: EdgeInsets.zero,
              constraints: BoxConstraints.tightFor(width: 28.w, height: 28.h),
              icon: Icon(
                _showAccountNumber
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.white54,
                size: 15.sp,
              ),
              tooltip: _showAccountNumber ? 'Sembunyikan' : 'Lihat nomor rekening',
            ),
          ),
          SizedBox(height: 5.h),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.075)),
          SizedBox(height: 11.h),
          _detailRow('Nominal Penarikan', _formatCurrency(widget.amount)),
          _detailRow('Biaya Admin', _adminFeeText),
          _detailRow(
            'Kode Penarikan',
            code ?? 'Belum tersedia',
            valueColor: code == null ? Colors.white54 : _neon,
            trailing: code == null
                ? null
                : IconButton(
                    onPressed: () => _copyText(
                      code,
                      'Kode penarikan berhasil disalin',
                    ),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(width: 28.w, height: 28.h),
                    icon: Icon(Icons.copy_rounded, color: _neon, size: 14.sp),
                    tooltip: 'Salin kode',
                  ),
          ),
          _detailRow('Waktu Pengajuan', _requestedAtText),
        ],
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    Color valueColor = Colors.white,
    Widget? trailing,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 105.w,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: 7.w),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: valueColor,
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: 3.w),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 12.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 46.h,
              child: ElevatedButton.icon(
                onPressed: _goToHome,
                icon: Icon(Icons.home_outlined, size: 17.sp),
                label: Text(
                  'Kembali ke Beranda',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _neon,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13.r),
                  ),
                ),
              ),
            ),
            if (_withdrawalCode != null)
              SizedBox(
                height: 34.h,
                child: TextButton.icon(
                  onPressed: () => _copyText(
                    _withdrawalCode!,
                    'Kode penarikan berhasil disalin',
                  ),
                  icon: Icon(Icons.copy_rounded, size: 13.sp),
                  label: Text(
                    'Salin Kode Penarikan',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
