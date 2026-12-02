
import 'package:cached_network_image/cached_network_image.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:solar_icons/solar_icons.dart';

import '../config.dart';
import '../services/mission_service.dart';

class MissionScreen extends StatefulWidget {
  final VoidCallback onBack;

  const MissionScreen({super.key, required this.onBack});

  @override
  State<MissionScreen> createState() => _MissionScreenState();
}

class _MissionScreenState extends State<MissionScreen>
    with SingleTickerProviderStateMixin {
  static const Color _background = Color(0xFF08090B);
  static const Color _cardColor = Color(0xFF15181B);
  static const Color _surfaceColor = Color(0xFF1D2125);
  static const Color _borderColor = Color(0xFF2A3035);
  static const Color _neonGreen = Color(0xFFC8FF00);
  static const Color _pendingColor = Color(0xFFFFC266);
  static const Color _rejectedColor = Color(0xFFFF737D);

  late final TabController _tabController;
  final MissionService _missionService = MissionService();

  final NumberFormat _numberFormat = NumberFormat.decimalPattern('id');
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  List<dynamic> _allMissions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadMissions();

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadMissions(silent: true);
      }
    });
  }

  Future<void> _loadMissions({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _isLoading = true);
    }

    final data = await _missionService.getMyMissions();

    if (!mounted) return;
    setState(() {
      _allMissions = data;
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(color: _background),
          ),
          // Gradasi utama seperti halaman Profil, tanpa card pembungkus.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 470.h,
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
          // Pantulan neon hijau di sisi kiri atas.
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
                    _neonGreen.withValues(alpha: 0.16),
                    _neonGreen.withValues(alpha: 0.045),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            ),
          ),
          // Highlight putih lembut di sisi kanan atas.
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
          // Memudarkan gradasi menjadi hitam sebelum area daftar submission.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 470.h,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      _background.withValues(alpha: 0.30),
                      _background,
                    ],
                    stops: const [0.52, 0.82, 1.0],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildCenteredAppBar(),
                SizedBox(height: 10.h),
                _buildStatusTabs(),
                SizedBox(height: 4.h),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: _neonGreen),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildMissionList('pending'),
                            _buildMissionList('approved'),
                            _buildMissionList('rejected'),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenteredAppBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 10.h),
      child: Row(
        children: [
          SizedBox(width: 36.w),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Submission ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.35,
                    ),
                  ),
                  TextSpan(
                    text: 'Saya',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w100,
                      letterSpacing: -0.45,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(width: 36.w),
        ],
      ),
    );
  }

  Widget _buildStatusTabs() {
    return Container(
      height: 44.h,
      margin: EdgeInsets.symmetric(horizontal: 18.w),
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.085),
          width: 0.8,
        ),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: _neonGreen,
        unselectedLabelColor: Colors.white70,
        labelStyle: TextStyle(
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 11.sp,
          fontWeight: FontWeight.w500,
        ),
        labelPadding: EdgeInsets.symmetric(horizontal: 3.w),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: EdgeInsets.all(1.w),
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: _neonGreen.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: _neonGreen.withValues(alpha: 0.30),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: _neonGreen.withValues(alpha: 0.07),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        tabs: [
          Tab(height: 36.h, text: 'Pending'),
          Tab(height: 36.h, text: 'Disetujui'),
          Tab(height: 36.h, text: 'Ditolak'),
        ],
      ),
    );
  }

  Widget _buildMissionList(String status) {
    final filtered = _allMissions.where((rawItem) {
      final item = _asMap(rawItem);
      return _normalizedStatus(item['status']) == status;
    }).toList();

    if (filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadMissions,
        color: _neonGreen,
        backgroundColor: _surfaceColor,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.19),
            FadeIn(
              duration: const Duration(milliseconds: 450),
              child: Column(
                children: [
                  Container(
                    width: 76.w,
                    height: 76.w,
                    decoration: BoxDecoration(
                      color: _neonGreen.withOpacity(0.07),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _neonGreen.withOpacity(0.15),
                      ),
                    ),
                    child: Icon(
                      SolarIconsOutline.clipboardList,
                      size: 34.sp,
                      color: _neonGreen,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'Belum ada submission ${_statusLabel(status).toLowerCase()}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    'Submission yang masuk akan ditampilkan di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12.sp,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Tarik ke bawah untuk memperbarui data.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadMissions,
      color: _neonGreen,
      backgroundColor: _surfaceColor,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 28.h),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildMissionCard(filtered[index], index);
        },
      ),
    );
  }

  String? _campaignImageUrl(Map<String, dynamic> bounty) {
    final rawImage =
        bounty['image_url'] ??
        bounty['thumbnail_url'] ??
        bounty['thumbnail'] ??
        bounty['image_path'];

    if (rawImage == null || rawImage.toString().trim().isEmpty) return null;

    final url = AppConfig.fixImageUrl(rawImage.toString());
    return url.isEmpty ? null : url;
  }

  Widget _buildMissionCard(dynamic rawItem, int index) {
    final item = _asMap(rawItem);
    final bounty = _asMap(item['bounty']);
    final campaignImageUrl = _campaignImageUrl(bounty);

    final status = _normalizedStatus(item['status']);
    final title = _asText(
      bounty['title'],
      fallback: 'Campaign tidak tersedia',
    );
    final views = _asInt(item['views_count']);
    final reward = _asInt(item['prize_amount']);
    final platform = _platformLabel(_asText(item['video_url'], fallback: ''));
    final rejectionReason = _asText(
      item['rejection_reason'],
      fallback: 'Alasan penolakan belum dicantumkan.',
    );
    final verificationCode = _asText(
      item['verification_code'],
      fallback: '#${item['id'] ?? '-'}',
    );

    final approvedAt = item['approved_at'];
    final dateValue = status == 'approved' && approvedAt != null
        ? approvedAt
        : item['created_at'];
    final dateCaption = status == 'approved' && approvedAt != null
        ? 'DISETUJUI'
        : 'DIAJUKAN';

    final rewardValue = switch (status) {
      'approved' => reward > 0
          ? _currencyFormat.format(reward)
          : 'Belum tercatat',
      'rejected' => 'Tidak diberikan',
      _ => 'Menunggu review',
    };

    final rewardCaption = switch (status) {
      'approved' => _payoutCaption(item['payout_status'], reward),
      'rejected' => 'Submission tidak disetujui',
      _ => 'Nilai final setelah peninjauan',
    };

    final rewardColor = switch (status) {
      'approved' => _neonGreen,
      'rejected' => _rejectedColor,
      _ => _pendingColor,
    };

    return FadeInUp(
      key: ValueKey('submission_${item['id'] ?? index}'),
      duration: const Duration(milliseconds: 420),
      delay: Duration(milliseconds: 55 * index.clamp(0, 5).toInt()),
      child: Container(
        margin: EdgeInsets.only(bottom: 13.h),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(21.r),
          border: Border.all(color: _borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.16),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20.r),
          child: Stack(
            children: [
              if (campaignImageUrl != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) {
                        return const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            Color(0xD9FFFFFF),
                            Color(0x40FFFFFF),
                            Colors.transparent,
                          ],
                          stops: [0.0, 0.28, 0.68, 1.0],
                        ).createShader(bounds);
                      },
                      child: Opacity(
                        opacity: status == 'approved' ? 0.42 : 0.32,
                        child: CachedNetworkImage(
                          imageUrl: campaignImageUrl,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          placeholder: (_, __) => const SizedBox.shrink(),
                          errorWidget: (_, __, ___) =>
                              const SizedBox.shrink(),
                          fadeInDuration: const Duration(milliseconds: 300),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.08),
                          Colors.black.withOpacity(0.16),
                          Colors.black.withOpacity(0.28),
                        ],
                        stops: const [0.0, 0.48, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(13.w),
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
                                'CAMPAIGN',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.05,
                                ),
                              ),
                              SizedBox(height: 5.h),
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.sp,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.25,
                                ),
                              ),
                              SizedBox(height: 9.h),
                              _buildPlatformChip(platform),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        _buildStatusBadge(status),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildMetricTile(
                              icon: Icons.visibility_outlined,
                              label: 'Views dilaporkan',
                              value: _numberFormat.format(views),
                              caption: 'Total views pada laporan',
                              accent: Colors.white70,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: _buildMetricTile(
                              icon: status == 'approved'
                                  ? Icons.account_balance_wallet_outlined
                                  : status == 'rejected'
                                      ? Icons.info_outline_rounded
                                      : Icons.hourglass_top_rounded,
                              label: status == 'approved'
                                  ? 'Reward disetujui'
                                  : 'Status reward',
                              value: rewardValue,
                              caption: rewardCaption,
                              accent: rewardColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (status == 'rejected') ...[
                      SizedBox(height: 12.h),
                      _buildRejectionReason(rejectionReason),
                    ],
                    SizedBox(height: 13.h),
                    Divider(color: _borderColor, height: 1, thickness: 1),
                    SizedBox(height: 11.h),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          color: Colors.white38,
                          size: 13.sp,
                        ),
                        SizedBox(width: 7.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dateCaption,
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.65,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                _formatDate(dateValue),
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(
                          constraints: BoxConstraints(maxWidth: 142.w),
                          padding: EdgeInsets.symmetric(
                            horizontal: 9.w,
                            vertical: 7.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.035),
                            borderRadius: BorderRadius.circular(9.r),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.tag_rounded,
                                color: Colors.white38,
                                size: 12.sp,
                              ),
                              SizedBox(width: 4.w),
                              Flexible(
                                child: Text(
                                  verificationCode,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 9.sp,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String label,
    required String value,
    required String caption,
    required Color accent,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: 74.h),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: _surfaceColor.withOpacity(0.80),
        borderRadius: BorderRadius.circular(11.r),
        border: Border.all(color: _borderColor.withOpacity(0.58)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 12.5.sp),
              SizedBox(width: 4.w),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 8.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 11.5.sp,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white38,
              fontSize: 8.sp,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformChip(String platform) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.045),
        borderRadius: BorderRadius.circular(7.r),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.play_circle_outline_rounded,
            color: Colors.white54,
            size: 12.sp,
          ),
          SizedBox(width: 5.w),
          Text(
            platform,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = switch (status) {
      'approved' => _neonGreen,
      'rejected' => _rejectedColor,
      _ => _pendingColor,
    };
    final label = switch (status) {
      'approved' => 'DISETUJUI',
      'rejected' => 'DITOLAK',
      _ => 'PENDING',
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(9.r),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.w,
            height: 5.w,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 5.w),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectionReason(String reason) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(11.w),
      decoration: BoxDecoration(
        color: _rejectedColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: _rejectedColor.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: _rejectedColor,
                size: 14.sp,
              ),
              SizedBox(width: 6.w),
              Text(
                'ALASAN PENOLAKAN',
                style: TextStyle(
                  color: _rejectedColor,
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            reason,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11.sp,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map(
        (key, itemValue) => MapEntry(key.toString(), itemValue),
      );
    }
    return <String, dynamic>{};
  }

  String _asText(dynamic value, {String fallback = '-'}) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  int _asInt(dynamic value) {
    if (value is num) return value.round();
    return num.tryParse(value?.toString() ?? '')?.round() ?? 0;
  }

  String _normalizedStatus(dynamic value) {
    final status = _asText(value, fallback: 'pending').toLowerCase();
    if (status == 'approved' || status == 'paid') return 'approved';
    if (status == 'rejected') return 'rejected';
    return 'pending';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'approved':
        return 'disetujui';
      case 'rejected':
        return 'ditolak';
      default:
        return 'pending';
    }
  }

  String _platformLabel(String videoUrl) {
    final url = videoUrl.toLowerCase();
    if (url.contains('tiktok.com')) return 'TikTok';
    if (url.contains('instagram.com')) return 'Instagram';
    if (url.contains('youtube.com') || url.contains('youtu.be')) {
      return 'YouTube';
    }
    return 'Video';
  }

  String _payoutCaption(dynamic payoutStatus, int amount) {
    final status = _asText(payoutStatus, fallback: '').toLowerCase();
    switch (status) {
      case 'paid':
        return 'Sudah dibayarkan';
      case 'partial':
        return 'Pembayaran sebagian';
      case 'unpaid':
        return amount > 0 ? 'Menunggu pembayaran' : 'Belum ada pembayaran';
      default:
        return amount > 0 ? 'Reward tercatat' : 'Nilai reward belum tercatat';
    }
  }

  String _formatDate(dynamic rawDate) {
    final date = DateTime.tryParse(rawDate?.toString() ?? '');
    if (date == null) return 'Tanggal tidak tersedia';
    return DateFormat('dd MMM yyyy').format(date.toLocal());
  }
}
