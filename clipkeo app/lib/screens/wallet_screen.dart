import 'dart:convert';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../services/wallet_service.dart';
import '../widgets/clipkeo_brand_lockup.dart';
import 'notification_screen.dart';
import 'withdrawal_detail_screen.dart';

class WalletScreen extends StatefulWidget {
  final VoidCallback onShowWithdraw;

  const WalletScreen({
    super.key,
    required this.onShowWithdraw,
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const Color _background = Color(0xFF08090B);
  static const Color _surface = Color(0xFF171A1D);
  static const Color _accent = Color(0xFFC8FF00);

  final WalletService _walletService = WalletService();
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  Map<String, dynamic> _walletData = {};
  bool _isLoading = true;
  String _displayName = 'Clipkeo Member';

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    await Future.wait([
      _fetchWalletData(),
      _fetchUserProfile(),
    ]);

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchWalletData() async {
    try {
      final data = await _walletService.getWalletDashboard();
      if (mounted) {
        setState(() => _walletData = data);
      }
    } catch (_) {
      // Keep the page usable; the next pull-to-refresh retries the request.
    }
  }

  Future<void> _fetchUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) return;

      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/user'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) return;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return;

      final userData = decoded['data'] ?? decoded;
      if (userData is! Map) return;

      if (!mounted) return;
      setState(() {
        _displayName = (userData['name'] ?? 'Clipkeo Member').toString();
      });
    } catch (_) {
      // The wallet balance remains available even if the profile request fails.
    }
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) => _currencyFormat.format(_asDouble(value));

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Tanggal tidak tersedia';
    return DateFormat('dd MMM yyyy, HH:mm').format(date.toLocal());
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationScreen(
          onBack: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final balance = _asDouble(_walletData['balance']);
    final totalIncome = _asDouble(_walletData['total_income']);
    final totalWithdrawal = _asDouble(_walletData['total_withdrawal']);
    final minimumWithdrawal = _asDouble(_walletData['min_withdraw'] ?? 50000);
    final unreadCount = int.tryParse(
          _walletData['unread_notifications_count']?.toString() ?? '0',
        ) ??
        0;

    final transactions =
        (_walletData['transactions'] as List?)?.whereType<Map>().toList() ??
            <Map>[];

    final withdrawalTransactions = transactions.where((transaction) {
      final type = (transaction['type'] ?? '').toString();
      return type == 'withdrawal' ||
          type == 'withdrawal_refund';
    }).toList();

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: _accent,
                  strokeWidth: 2.5,
                ),
              )
            : RefreshIndicator(
                onRefresh: _fetchAllData,
                color: _accent,
                backgroundColor: _surface,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 22.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(unreadCount),
                      SizedBox(height: 18.h),
                      FadeInDown(
                        duration: const Duration(milliseconds: 650),
                        child: _buildBalanceCard(
                          balance: balance,
                          totalIncome: totalIncome,
                          totalWithdrawal: totalWithdrawal,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      _buildWithdrawButton(
                        balance: balance,
                        minimumWithdrawal: minimumWithdrawal,
                      ),
                      SizedBox(height: 9.h),
                      Center(
                        child: Text(
                          balance < minimumWithdrawal
                              ? 'Minimum penarikan ${_money(minimumWithdrawal)}. Kumpulkan saldo lagi ya!'
                              : 'Penarikan minimum ${_money(minimumWithdrawal)}.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 10.sp,
                            height: 1.4,
                          ),
                        ),
                      ),
                      SizedBox(height: 22.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Riwayat Penarikan',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15.5.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (withdrawalTransactions.isNotEmpty)
                            Text(
                              '${withdrawalTransactions.length} transaksi',
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: 9.5.sp,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 10.h),
                      if (withdrawalTransactions.isEmpty)
                        _buildEmptyState()
                      else
                        ...withdrawalTransactions.map(_buildWithdrawalItem),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader(int unreadCount) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Saldo',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19.sp,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
        ),
        Material(
          color: _surface,
          borderRadius: BorderRadius.circular(10.r),
          child: InkWell(
            onTap: _openNotifications,
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                    size: 18.sp,
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      top: 5.h,
                      right: 5.w,
                      child: Container(
                        constraints: BoxConstraints(
                          minWidth: 14.w,
                          minHeight: 14.w,
                        ),
                        padding: EdgeInsets.symmetric(horizontal: 4.w),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF4D5E),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            unreadCount > 99 ? '99+' : '$unreadCount',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceCard({
    required double balance,
    required double totalIncome,
    required double totalWithdrawal,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(13.w, 13.h, 13.w, 13.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1B2410),
            Color(0xFF101510),
            Color(0xFF101113),
          ],
          stops: [0, 0.48, 1],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: _accent.withOpacity(0.55), width: 1),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.11),
            blurRadius: 18,
            spreadRadius: 1,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 14,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14.w,
            top: 28.h,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.075,
                child: SvgPicture.asset(
                  'assets/images/clipkeo_splash_mark.svg',
                  width: 125.w,
                  fit: BoxFit.contain,
                  semanticsLabel: 'Logo Clipkeo',
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipkeoBrandLockup(
                markWidth: 29.w,
                markHeight: 18.h,
                wordmarkWidth: 54.w,
                wordmarkHeight: 18.h,
                gap: 3.w,
              ),
              SizedBox(height: 12.h),
              Text(
                'Saldo Tersedia',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                _money(balance),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.1,
                ),
              ),
              SizedBox(height: 14.h),
              Container(
                height: 1,
                color: Colors.white.withOpacity(0.14),
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryValue(
                      label: _walletData['role']?.toString() == 'publisher'
                          ? 'Total Deposit'
                          : 'Total Penghasilan',
                      value: _money(totalIncome),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 30.h,
                    color: Colors.white.withOpacity(0.18),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _buildSummaryValue(
                      label: 'Total Penarikan',
                      value: _money(totalWithdrawal),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 3.h),
              Text(
                _displayName.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _accent.withOpacity(0.82),
                  fontSize: 8.5.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryValue({
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white60,
            fontSize: 9.5.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildWithdrawButton({
    required double balance,
    required double minimumWithdrawal,
  }) {
    final canWithdraw = balance >= minimumWithdrawal;

    return SizedBox(
      width: double.infinity,
      height: 44.h,
      child: ElevatedButton(
        onPressed: canWithdraw ? widget.onShowWithdraw : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          disabledBackgroundColor: const Color(0xFF292C2E),
          foregroundColor: Colors.black,
          disabledForegroundColor: Colors.white38,
          elevation: canWithdraw ? 8 : 0,
          shadowColor: _accent.withOpacity(0.28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_balance_wallet_rounded, size: 16.sp),
            SizedBox(width: 7.w),
            Text(
              'Tarik Saldo',
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 13.w),
      decoration: BoxDecoration(
        color: _surface.withOpacity(0.55),
        borderRadius: BorderRadius.circular(13.r),
        border: Border.all(color: Colors.white.withOpacity(0.055)),
      ),
      child: Column(
        children: [
          Container(
            width: 54.w,
            height: 54.w,
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.07),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: _accent.withOpacity(0.8),
              size: 26.sp,
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            'Belum ada riwayat penarikan',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 9.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            'Riwayat penarikan akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white38,
              fontSize: 9.sp,
            ),
          ),
        ],
      ),
    );
  }

  int? _withdrawalIdFor(Map transaction) {
    final type = (transaction['type'] ?? '').toString();
    if (!['withdrawal', 'platform_fee', 'withdrawal_refund'].contains(type)) {
      return null;
    }

    final linkedId = int.tryParse(
      transaction['withdrawal_request_id']?.toString() ?? '',
    );
    if (linkedId != null) return linkedId;

    final reference = (transaction['reference_id'] ?? '').toString();
    final parts = reference.split('-');
    final wdIndex = parts.indexOf('WD');
    if (wdIndex < 0 || wdIndex + 1 >= parts.length) return null;

    // Format penolakan: WD-REJECT-{id}-{random}.
    if (wdIndex + 2 < parts.length && parts[wdIndex + 1] == 'REJECT') {
      return int.tryParse(parts[wdIndex + 2]);
    }

    // Format API lama: WD-{id}-{random}; format web: WD-{timestamp}-{id}.
    final firstNumber = int.tryParse(parts[wdIndex + 1]);
    final lastNumber = int.tryParse(parts.last);
    if (parts[wdIndex + 1].length >= 8 && lastNumber != null) {
      return lastNumber;
    }
    if (firstNumber != null) return firstNumber;
    return lastNumber;
  }

  Future<void> _openWithdrawalDetail(int withdrawalId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WithdrawalDetailScreen(withdrawalId: withdrawalId),
      ),
    );
    if (mounted) await _fetchWalletData();
  }

  Widget _buildWithdrawalItem(Map transaction) {
    final type = (transaction['type'] ?? '').toString();
    final status = (transaction['withdrawal_status'] ??
            transaction['status'] ??
            'pending')
        .toString();
    final isRefund = type == 'withdrawal_refund';
    final isFee = type == 'platform_fee';
    final amount = _asDouble(transaction['amount']);
    final withdrawalId = _withdrawalIdFor(transaction);

    final title = isFee
        ? 'Biaya admin penarikan'
        : isRefund
            ? 'Pengembalian dana penarikan'
            : (transaction['description'] ?? 'Penarikan saldo').toString();

    final isSuccess = status == 'success' || status == 'completed';
    final isFailed = status == 'failed' || status == 'rejected';
    final amountColor = isRefund || isSuccess
        ? const Color(0xFF75D99A)
        : isFailed
            ? const Color(0xFFFF7777)
            : _accent;

    final statusColor = isSuccess
        ? const Color(0xFF75D99A)
        : isFailed
            ? const Color(0xFFFF7777)
            : _accent;

    final statusLabel = isSuccess
        ? 'BERHASIL'
        : isFailed
            ? 'GAGAL'
            : status == 'processing'
                ? 'DIPROSES'
                : 'MENUNGGU';

    return FadeInUp(
      duration: const Duration(milliseconds: 380),
      child: Container(
        margin: EdgeInsets.only(bottom: 8.h),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(13.r),
          border: Border.all(color: Colors.white.withOpacity(0.055)),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(13.r),
          child: InkWell(
            onTap: withdrawalId == null
                ? null
                : () => _openWithdrawalDetail(withdrawalId),
            borderRadius: BorderRadius.circular(13.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
              child: Row(
                children: [
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(
                      color: amountColor.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isRefund
                          ? Icons.assignment_return_outlined
                          : Icons.account_balance_wallet_outlined,
                      color: amountColor,
                      size: 16.sp,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          _formatDate(transaction['created_at']),
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 9.sp,
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 8.5.sp,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 5.w),
                  Text(
                    '${isRefund ? '+' : '-'} ${_money(amount)}',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: amountColor,
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (withdrawalId != null) ...[
                    SizedBox(width: 2.w),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white38,
                      size: 16.sp,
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
}
