import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class TypographyPreviewScreen extends StatefulWidget {
  const TypographyPreviewScreen({super.key});

  @override
  State<TypographyPreviewScreen> createState() =>
      _TypographyPreviewScreenState();
}

class _TypographyPreviewScreenState extends State<TypographyPreviewScreen> {
  static const Color _background = Color(0xFF0D0D0F);
  static const Color _surface = Color(0xFF19191C);
  static const Color _lime = Color(0xFFC8FF00);
  static const Color _muted = Color(0xFF929298);

  String _selectedFontId = 'poppins';

  static const List<_FontOption> _fontOptions = [
    _FontOption(
      id: 'poppins',
      name: 'Poppins',
      description: 'Geometris, ramah, dan sudah menjadi font aplikasi saat ini.',
      isCurrent: true,
    ),
    _FontOption(
      id: 'jakarta',
      name: 'Plus Jakarta Sans',
      description: 'Modern, elegan, dan tetap terasa hangat.',
    ),
    _FontOption(
      id: 'inter',
      name: 'Inter',
      description: 'Bersih, tegas, dan sangat berorientasi pada antarmuka.',
    ),
  ];

  TextStyle _fontStyle(
    _FontOption option, {
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = Colors.white,
    double height = 1.25,
    double? letterSpacing,
  }) {
    final baseStyle = TextStyle(
      fontSize: size.sp,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

    if (option.id == 'poppins') {
      return baseStyle.copyWith(fontFamily: 'Poppins');
    }

    return GoogleFonts.getFont(
      option.id == 'jakarta' ? 'Plus Jakarta Sans' : 'Inter',
      textStyle: baseStyle,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 4.w,
        title: Text(
          'Preview Tipografi',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 30.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildIntro(),
              SizedBox(height: 20.h),
              ..._fontOptions.map(
                (option) => Padding(
                  padding: EdgeInsets.only(bottom: 16.h),
                  child: _buildFontCard(option),
                ),
              ),
              _buildSelectionNote(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/clipkeo_logo_mark.webp',
                width: 34.w,
                height: 34.w,
                fit: BoxFit.contain,
              ),
              SizedBox(width: 10.w),
              Text(
                'Clipkeo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10.w,
                  vertical: 6.h,
                ),
                decoration: BoxDecoration(
                  color: _lime.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(30.r),
                ),
                child: Text(
                  'DESIGN LAB',
                  style: TextStyle(
                    color: _lime,
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          Text(
            'Pilih karakter tipografi Clipkeo',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Ketiga font menggunakan contoh konten, ukuran, dan bobot yang sama. Ketuk kartu untuk menandai font yang sedang Anda pertimbangkan.',
            style: TextStyle(
              color: _muted,
              fontSize: 12.sp,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFontCard(_FontOption option) {
    final isSelected = _selectedFontId == option.id;

    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: () => setState(() => _selectedFontId = option.id),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(17.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: isSelected
                  ? _lime.withValues(alpha: 0.85)
                  : Colors.white.withValues(alpha: 0.07),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          option.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          option.description,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 10.sp,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _buildTag(
                    option.isCurrent ? 'SAAT INI' : (isSelected ? 'DIPILIH' : 'KANDIDAT'),
                    option.isCurrent || isSelected,
                  ),
                ],
              ),
              SizedBox(height: 18.h),
              Text(
                'Halo, Creator!',
                style: _fontStyle(
                  option,
                  size: 21,
                  weight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              SizedBox(height: 5.h),
              Text(
                'Temukan campaign baru dan mulai berkarya bersama Clipkeo.',
                style: _fontStyle(
                  option,
                  size: 11,
                  color: const Color(0xFFB8B8BE),
                  height: 1.45,
                ),
              ),
              SizedBox(height: 15.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: const Color(0xFF101012),
                  borderRadius: BorderRadius.circular(15.r),
                  border: Border.all(
                    color: _lime.withValues(alpha: 0.28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SALDO TERSEDIA',
                      style: _fontStyle(
                        option,
                        size: 9,
                        weight: FontWeight.w600,
                        color: _muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    SizedBox(height: 5.h),
                    Text(
                      'Rp 262.000',
                      style: _fontStyle(
                        option,
                        size: 27,
                        weight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    SizedBox(height: 13.h),
                    Container(
                      width: double.infinity,
                      height: 43.h,
                      decoration: BoxDecoration(
                        color: _lime,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 17.sp,
                            color: Colors.black,
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            'Tarik Saldo',
                            style: _fontStyle(
                              option,
                              size: 13,
                              weight: FontWeight.w800,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 15.h),
              Text(
                'CONTOH RIWAYAT TRANSAKSI',
                style: _fontStyle(
                  option,
                  size: 9,
                  weight: FontWeight.w700,
                  color: _muted,
                  letterSpacing: 0.6,
                ),
              ),
              SizedBox(height: 10.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFF392126),
                      borderRadius: BorderRadius.circular(11.r),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: const Color(0xFFFF7D88),
                      size: 19.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Penarikan ke rekening tujuan',
                          style: _fontStyle(
                            option,
                            size: 11,
                            weight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '30 Nov 2026 · 08.41',
                          style: _fontStyle(
                            option,
                            size: 9,
                            color: _muted,
                          ),
                        ),
                        SizedBox(height: 5.h),
                        Text(
                          'DIPROSES',
                          style: _fontStyle(
                            option,
                            size: 9,
                            weight: FontWeight.w800,
                            color: _lime,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    '− Rp 112.500',
                    textAlign: TextAlign.end,
                    style: _fontStyle(
                      option,
                      size: 10,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFF7D88),
                    ),
                  ),
                ],
              ),
              if (isSelected) ...[
                SizedBox(height: 13.h),
                Row(
                  children: [
                    Icon(Icons.check_circle, color: _lime, size: 15.sp),
                    SizedBox(width: 6.w),
                    Text(
                      'Font ini sedang Anda tandai',
                      style: TextStyle(
                        color: _lime,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String label, bool highlighted) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: highlighted
            ? _lime.withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(30.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: highlighted ? _lime : _muted,
          fontSize: 8.sp,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSelectionNote() {
    final selected = _fontOptions.firstWhere(
      (option) => option.id == _selectedFontId,
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: _lime.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: _lime.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: _lime, size: 18.sp),
          SizedBox(width: 9.w),
          Expanded(
            child: Text(
              'Pilihan sementara Anda: ${selected.name}. Font belum diterapkan ke aplikasi. Sampaikan pilihan akhir setelah membandingkan tampilannya.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 10.sp,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FontOption {
  final String id;
  final String name;
  final String description;
  final bool isCurrent;

  const _FontOption({
    required this.id,
    required this.name,
    required this.description,
    this.isCurrent = false,
  });
}
