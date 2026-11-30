import 'package:animate_do/animate_do.dart'; // Untuk animasi masuk
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:solar_icons/solar_icons.dart';
import 'main_screen.dart'; // Pastikan import MainScreen untuk tombol "Go to Home"
import 'package:intl/intl.dart';

class WithdrawSuccessScreen extends StatelessWidget {
  final String amount;
  final String finalAmount; // [FIX] Definisi variabel baru
  final String bankName;
  final String? withdrawalStatus;

  const WithdrawSuccessScreen({
    super.key,
    required this.amount,
    required this.finalAmount,
    required this.bankName,
    this.withdrawalStatus,
  });

  String get _statusTitle => switch (withdrawalStatus) {
    'completed' => 'Penarikan Berhasil',
    'processing' => 'Penarikan Diproses',
    'rejected' => 'Penarikan Ditolak',
    _ => 'Permintaan Penarikan Diterima',
  };

  String _statusDescription() {
    final netAmount = NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(double.parse(finalAmount));

    return switch (withdrawalStatus) {
      'completed' => 'Dana bersih sebesar $netAmount telah selesai diproses.',
      'processing' =>
        'Dana bersih sebesar $netAmount sedang diproses oleh penyedia pembayaran.',
      'rejected' =>
        'Permintaan sebelumnya ditolak. Periksa saldo dan riwayat transaksi untuk memastikan pengembalian dana.',
      _ =>
        'Dana bersih sebesar $netAmount menunggu persetujuan Admin. Dana belum dikirim ke rekening.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isRejected = withdrawalStatus == 'rejected';

    return Scaffold(
      backgroundColor: const Color(0xFF08090B),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Spacer(),

              Text(
                'CLIPKEO',
                style: TextStyle(
                  color: const Color(0xFFC8FF00),
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
              SizedBox(height: 22.h),

              // --- 1. ILUSTRASI SUKSES (ANIMATED) ---
              ZoomIn(
                duration: const Duration(milliseconds: 500),
                child: Container(
                  width: 120.w,
                  height: 120.w,
                  decoration: BoxDecoration(
                    color: isRejected
                          ? Colors.red.withValues(alpha: 0.12)
                          : const Color(0xFFC8FF00).withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 80.w,
                      height: 80.w,
                      decoration: BoxDecoration(
                        color: isRejected ? Colors.red : const Color(0xFFC8FF00),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 20,
                            offset: Offset(0, 10),
                          )
                        ],
                      ),
                      child: Icon(
                        isRejected ? Icons.error_outline_rounded : SolarIconsBold.checkCircle,
                        size: 40.sp,
                        color: isRejected ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: 40.h),

              // --- 2. TEKS KETERANGAN ---
              FadeInUp(
                delay: const Duration(milliseconds: 300),
                child: Column(
                  children: [
                    Text(
                      _statusTitle,
                      style: TextStyle(
                        fontSize: 24.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      _statusDescription(),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.sp, color: Colors.white70, height: 1.5),
                    ),
                  ],
                ),
              ),

              Spacer(),

              // --- 3. TOMBOL GO TO HOME ---
              FadeInUp(
                delay: const Duration(milliseconds: 600),
                child: GestureDetector(
                  onTap: () {
                    // Kembali ke Main Screen dan hapus semua history halaman sebelumnya
                    // Agar user tidak bisa tekan "Back" ke halaman sukses lagi
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const MainScreen()),
                      (route) => false,
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: 18.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8FF00), // Lime Green
                      borderRadius: BorderRadius.circular(30.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 5,
                          offset: const Offset(0, 5),
                        )
                      ],
                    ),
                    child: Center(
                      child: Text(
                        "Kembali ke Beranda",
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }
}