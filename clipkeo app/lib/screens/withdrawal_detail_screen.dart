import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../services/wallet_service.dart';
import 'withdraw_success_screen.dart';

/// Loads the latest server-side state and opens the shared withdrawal receipt.
class WithdrawalDetailScreen extends StatefulWidget {
  final int withdrawalId;

  const WithdrawalDetailScreen({
    super.key,
    required this.withdrawalId,
  });

  @override
  State<WithdrawalDetailScreen> createState() => _WithdrawalDetailScreenState();
}

class _WithdrawalDetailScreenState extends State<WithdrawalDetailScreen> {
  final WalletService _walletService = WalletService();
  late Future<Map<String, dynamic>> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = _walletService.getWithdrawalDetails(widget.withdrawalId);
  }

  void _retry() {
    setState(() {
      _detailFuture = _walletService.getWithdrawalDetails(widget.withdrawalId);
    });
  }

  DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  bool _asBool(dynamic value) {
    return value == true || value?.toString() == '1' || value?.toString() == 'true';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _detailFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _buildLoading();
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _buildError(snapshot.error?.toString());
        }

        final data = snapshot.data!;
        final status = (data['status'] ?? 'pending').toString();
        final externalReference = data['external_ref']?.toString();
        final reference = externalReference != null && externalReference.isNotEmpty
            ? externalReference
            : null;

        return WithdrawSuccessScreen(
          amount: data['amount_requested']?.toString() ?? '0',
          finalAmount: data['amount_final']?.toString() ?? '0',
          bankName: data['bank_name']?.toString() ?? 'Bank',
          accountName: data['account_name']?.toString() ?? '-',
          accountNumber: data['account_number']?.toString() ?? '-',
          withdrawalId: int.tryParse(data['wd_id']?.toString() ?? '') ??
              widget.withdrawalId,
          withdrawalStatus: status,
          requestedAt: _date(data['requested_at']),
          failureReason: data['rejection_reason']?.toString(),
          transferReference: reference,
          processedAt: _date(data['processed_at']),
          refundConfirmed: _asBool(data['refund_confirmed']),
          refundedAt: _date(data['refunded_at']),
        );
      },
    );
  }

  Widget _buildLoading() {
    return Scaffold(
      backgroundColor: const Color(0xFF090A0C),
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF10180A),
                    Color(0xFF111719),
                    Color(0xFF090A0C),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 28.w,
                    height: 28.w,
                    child: const CircularProgressIndicator(
                      color: Color(0xFFC8FF00),
                      strokeWidth: 2.4,
                    ),
                  ),
                  SizedBox(height: 13.h),
                  Text(
                    'Memuat detail penarikan',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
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

  Widget _buildError(String? error) {
    return Scaffold(
      backgroundColor: const Color(0xFF090A0C),
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF10180A),
                    Color(0xFF111719),
                    Color(0xFF090A0C),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 28.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      color: const Color(0xFFC8FF00),
                      size: 38.sp,
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      'Detail transaksi belum tersedia',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      'Periksa koneksi internet, lalu coba muat ulang detail penarikan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10.sp,
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text(
                            'Kembali',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        ElevatedButton(
                          onPressed: _retry,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFC8FF00),
                            foregroundColor: Colors.black,
                            elevation: 0,
                          ),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                    if (error != null) ...[
                      SizedBox(height: 8.h),
                      Text(
                        error.replaceFirst('Exception: ', ''),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white30,
                          fontSize: 8.sp,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
