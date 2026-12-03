import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../widgets/clipkeo_brand_lockup.dart';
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
  final String? failureReason;
  final String? transferReference;
  final DateTime? processedAt;
  final bool refundConfirmed;
  final DateTime? refundedAt;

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
    this.failureReason,
    this.transferReference,
    this.processedAt,
    this.refundConfirmed = false,
    this.refundedAt,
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

  String get _normalizedStatus =>
      (widget.withdrawalStatus ?? 'pending').toLowerCase();

  bool get _isRejected =>
      _normalizedStatus == 'rejected' || _normalizedStatus == 'failed';
  bool get _isCompleted =>
      _normalizedStatus == 'completed' || _normalizedStatus == 'success';
  bool get _isProcessing =>
      _normalizedStatus == 'processing' ||
      _normalizedStatus == 'in_progress' ||
      _normalizedStatus == 'in-transit';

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
    if (_isRejected) return 'Penarikan Gagal';
    if (_isCompleted) return 'Penarikan Berhasil';
    if (_isProcessing) return 'Penarikan Diproses';
    return 'Permintaan Penarikan Diterima';
  }

  String get _statusLabel {
    if (_isRejected) return 'GAGAL';
    if (_isCompleted) return 'BERHASIL';
    if (_isProcessing) return 'SEDANG DIPROSES';
    return 'MENUNGGU PERSETUJUAN';
  }

  String get _summaryAmount {
    return _isRejected ? widget.amount : widget.finalAmount;
  }

  String get _summaryCaption {
    if (_isRejected) {
      return widget.refundConfirmed
          ? 'Total dana telah dikembalikan ke saldo Clipkeo'
          : 'Nominal penarikan yang gagal diproses';
    }
    if (_isCompleted) return 'Dana bersih berhasil dikirim ke rekening';
    if (_isProcessing) return 'Dana bersih sedang diproses ke rekening';
    return 'Dana bersih setelah biaya admin';
  }

  String get _summaryTitle {
    if (_isCompleted) return 'DANA DITERIMA';
    if (_isRejected) return 'PENARIKAN GAGAL';
    return 'RINGKASAN PENARIKAN';
  }

  Color get _summaryAmountColor =>
      _isRejected ? const Color(0xFFFF626B) : _neon;

  String get _statusDescription {
    final requestedAmount = _formatCurrency(widget.amount);
    final netAmount = _formatCurrency(widget.finalAmount);
    if (_isRejected) {
      final reason = widget.failureReason?.trim();
      final reasonText = reason == null || reason.isEmpty
          ? ''
          : ' Alasan: $reason.';
      final refundText = widget.refundConfirmed
          ? ' Seluruh nominal penarikan telah dikembalikan ke saldo Clipkeo.'
          : ' Status pengembalian dana sedang diverifikasi.';
      return 'Permintaan penarikan sebesar $requestedAmount gagal diproses.$reasonText$refundText';
    }
    if (_isCompleted) {
      return 'Dana bersih sebesar $netAmount telah berhasil dikirim ke rekening tujuan.';
    }
    if (_isProcessing) {
      return 'Dana bersih sebesar $netAmount telah disetujui dan sedang diproses ke rekening tujuan.';
    }
    return 'Permintaan penarikan sebesar $requestedAmount sudah tercatat. Dana bersih $netAmount menunggu persetujuan Admin dan belum dikirim ke rekening.';
  }

  String _formatTimelineDate(DateTime? date) {
    if (date == null) return '';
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
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0B0D0A),
                    Color(0xFF172207),
                    Color(0xFF151B1E),
                    Color(0xFF090A0C),
                  ],
                  stops: [0.0, 0.34, 0.68, 1.0],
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

          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 3.h),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                _buildAnimatedStatusIcon(),
                                SizedBox(height: 7.h),
                                Text(
                                  _statusTitle,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17.sp,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                                  child: Text(
                                    _statusDescription,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 9.5.sp,
                                      height: 1.35,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                _buildStatusCard(),
                                SizedBox(height: 8.h),
                                _buildTransactionCard(),
                                SizedBox(height: 10.h),
                                _buildTimeline(),
                                SizedBox(height: 8.h),
                              ],
                            ),
                          ),
                        ),
                        _buildBottomActions(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    // Ruang header dipertahankan; identitas Clipkeo kini berada di dalam
    // card ringkasan penarikan agar halaman lebih fokus pada transaksi.
    return SizedBox(height: 5.h);
  }

  Widget _buildAnimatedStatusIcon() {
    return FadeTransition(
      opacity: _entryFade,
      child: ScaleTransition(
        scale: _entryScale,
        child: SizedBox(
          width: 78.w,
          height: 78.w,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 78.w,
                height: 78.w,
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
                width: 56.w,
                height: 56.w,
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
                  size: 26.sp,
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
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 8.h),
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
            width: 30.w,
            height: 30.w,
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
                    fontSize: 7.5.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  _statusLabel,
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 9.5.sp,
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
            size: 15.sp,
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard() {
    final code = _withdrawalCode;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(11.w),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14.r),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  _summaryTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 7.5.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              ClipkeoBrandLockup(
                markWidth: 24.w,
                markHeight: 15.h,
                wordmarkWidth: 46.w,
                wordmarkHeight: 15.h,
                gap: 2.w,
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Center(
            child: Column(
              children: [
                Text(
                  _formatCurrency(_summaryAmount),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _summaryAmountColor,
                    fontSize: 21.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  _summaryCaption,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 8.5.sp,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.075)),
          SizedBox(height: 8.h),
          Text(
            'DETAIL PENERIMA',
            style: TextStyle(
              color: _neon,
              fontSize: 7.5.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          SizedBox(height: 7.h),
          _detailRow('Nama Penerima', widget.accountName),
          _detailRow('Bank Tujuan', widget.bankName),
          _detailRow(
            'Nomor Rekening',
            _displayAccountNumber,
            leadingValueIcon: IconButton(
              onPressed: () => setState(
                () => _showAccountNumber = !_showAccountNumber,
              ),
              padding: EdgeInsets.zero,
              constraints: BoxConstraints.tightFor(width: 16.w, height: 16.h),
              visualDensity: VisualDensity.compact,
              icon: Icon(
                _showAccountNumber
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.white54,
                size: 11.5.sp,
              ),
              tooltip: _showAccountNumber ? 'Sembunyikan' : 'Lihat nomor rekening',
            ),
          ),
          SizedBox(height: 2.h),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.075)),
          SizedBox(height: 7.h),
          _detailRow('Nominal Penarikan', _formatCurrency(widget.amount)),
          _detailRow('Biaya Admin', _adminFeeText),
          if (_isRejected)
            _detailRow(
              'Dana Dikembalikan',
              widget.refundConfirmed
                  ? _formatCurrency(widget.amount)
                  : 'Belum terkonfirmasi',
              valueColor: widget.refundConfirmed
                  ? const Color(0xFF75D99A)
                  : const Color(0xFFFF626B),
            ),
          _detailRow(
            'Kode Penarikan',
            code ?? 'Belum tersedia',
            valueColor: code == null ? Colors.white54 : _neon,
            leadingValueIcon: code == null
                ? null
                : IconButton(
                    onPressed: () => _copyText(
                      code,
                      'Kode penarikan berhasil disalin',
                    ),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(width: 16.w, height: 16.h),
              visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.copy_rounded,
                      color: _neon,
                      size: 11.5.sp,
                    ),
                    tooltip: 'Salin kode',
                  ),
          ),
          if (widget.transferReference != null &&
              widget.transferReference!.trim().isNotEmpty)
            _detailRow(
              'Referensi Transfer',
              widget.transferReference!,
              valueColor: _neon,
              leadingValueIcon: IconButton(
                onPressed: () => _copyText(
                  widget.transferReference!,
                  'Referensi transfer berhasil disalin',
                ),
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tightFor(width: 16.w, height: 16.h),
              visualDensity: VisualDensity.compact,
                icon: Icon(Icons.copy_rounded, color: _neon, size: 11.5.sp),
                tooltip: 'Salin referensi transfer',
              ),
            ),
          _detailRow('Waktu Pengajuan', _requestedAtText),
        ],
      ),
    );
  }


  Widget _buildTimeline() {
    final steps = <Map<String, dynamic>>[
      {
        'title': 'Permintaan diterima',
        'subtitle': _requestedAtText,
        'state': 'done',
      },
    ];

    if (_isRejected) {
      final reason = widget.failureReason?.trim();
      steps.add({
        'title': 'Penarikan gagal',
        'subtitle': reason == null || reason.isEmpty
            ? 'Permintaan tidak dapat diproses.'
            : reason,
        'state': 'failed',
      });
      steps.add({
        'title': 'Pengembalian saldo',
        'subtitle': widget.refundConfirmed
            ? 'Dana telah dikembalikan ke saldo Clipkeo${widget.refundedAt == null ? '' : ' • ${_formatTimelineDate(widget.refundedAt)}'}'
            : 'Pengembalian dana belum terkonfirmasi.',
        'state': widget.refundConfirmed ? 'done' : 'active',
      });
    } else {
      steps.add({
        'title': 'Verifikasi Admin',
        'subtitle': _isProcessing || _isCompleted
            ? 'Permintaan telah disetujui.'
            : 'Menunggu persetujuan Admin.',
        'state': _isProcessing || _isCompleted ? 'done' : 'active',
      });
      steps.add({
        'title': 'Dana dikirim ke rekening',
        'subtitle': _isCompleted
            ? 'Transfer berhasil dikonfirmasi${widget.processedAt == null ? '' : ' • ${_formatTimelineDate(widget.processedAt)}'}'
            : _isProcessing
                ? 'Sedang diproses oleh penyedia pembayaran.'
                : 'Dana belum dikirim ke rekening.',
        'state': _isCompleted
            ? 'done'
            : _isProcessing
                ? 'active'
                : 'waiting',
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.timeline_rounded, color: _neon, size: 13.sp),
            SizedBox(width: 6.w),
            Text(
              'PROSES PENARIKAN',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 8.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.85,
              ),
            ),
            const Spacer(),
            Text(
              _isRejected
                  ? 'PERLU PERHATIAN'
                  : _isCompleted
                      ? 'SELESAI'
                      : _isProcessing
                          ? 'DALAM PROSES'
                          : 'MENUNGGU VERIFIKASI',
              style: TextStyle(
                color: _isRejected ? const Color(0xFFFF626B) : _statusColor,
                fontSize: 7.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.45,
              ),
            ),
          ],
        ),
        SizedBox(height: 7.h),
        ...List.generate(steps.length, (index) {
          final step = steps[index];
          return _buildTimelineStep(
            title: step['title'] as String,
            subtitle: step['subtitle'] as String,
            state: step['state'] as String,
            isLast: index == steps.length - 1,
          );
        }),
      ],
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required String state,
    required bool isLast,
  }) {
    final color = state == 'failed'
        ? const Color(0xFFFF626B)
        : state == 'waiting'
            ? Colors.white30
            : state == 'active'
                ? _isRejected
                    ? const Color(0xFFFFC857)
                    : _statusColor
                : _neon;
    final icon = state == 'done'
        ? Icons.check_rounded
        : state == 'failed'
            ? Icons.close_rounded
            : state == 'active'
                ? Icons.more_horiz_rounded
                : Icons.circle_outlined;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 16.w,
            child: Column(
              children: [
                Container(
                  width: 15.w,
                  height: 15.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.13),
                    border: Border.all(
                      color: color.withValues(alpha: 0.55),
                      width: 0.8,
                    ),
                  ),
                  child: Icon(icon, color: color, size: 9.sp),
                ),
                if (!isLast)
                  Container(
                    width: 1,
                    height: 18.h,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 1.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: state == 'waiting' ? Colors.white54 : Colors.white,
                      fontSize: 8.8.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 7.8.sp,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    Color valueColor = Colors.white,
    Widget? leadingValueIcon,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 98.w,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 8.5.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: 7.w),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (leadingValueIcon != null) ...[
                  leadingValueIcon,
                  SizedBox(width: 3.w),
                ],
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: valueColor,
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Padding(
      padding: EdgeInsets.fromLTRB(0, 3.h, 0, 1.h),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 40.h,
              child: ElevatedButton.icon(
                onPressed: _goToHome,
                icon: Icon(Icons.home_outlined, size: 15.sp),
                label: Text(
                  'Kembali ke Beranda',
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _neon,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11.r),
                  ),
                ),
              ),
            ),
            if (_withdrawalCode != null)
              SizedBox(
                height: 27.h,
                child: TextButton.icon(
                  onPressed: () => _copyText(
                    _withdrawalCode!,
                    'Kode penarikan berhasil disalin',
                  ),
                  icon: Icon(Icons.copy_rounded, size: 11.sp),
                  label: Text(
                    'Salin Kode Penarikan',
                    style: TextStyle(
                      fontSize: 9.sp,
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
    );
  }
}
