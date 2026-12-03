import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../config.dart';
import '../utils/route_animation.dart';
import '../widgets/clipkeo_brand_lockup.dart';
import 'job_detail_screen.dart';

class SearchCampaignScreen extends StatefulWidget {
  final VoidCallback onBack;
  final bool isHome;
  final VoidCallback? onShowNotification;

  const SearchCampaignScreen({
    super.key,
    required this.onBack,
    this.isHome = false,
    this.onShowNotification,
  });

  @override
  State<SearchCampaignScreen> createState() => _SearchCampaignScreenState();
}

class _SearchCampaignScreenState extends State<SearchCampaignScreen> {
  static const Color _background = Color(0xFF0D0D0F);
  static const Color _surface = Color(0xFF17181C);
  static const Color _surfaceElevated = Color(0xFF202126);
  static const Color _lime = Color(0xFFC8FF00);
  static const Color _primaryText = Color(0xFFF5F7FA);
  static const Color _secondaryText = Color(0xFFA7ADB7);
  static const Color _mutedText = Color(0xFF737982);

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final PageController _heroPageController = PageController(viewportFraction: 0.985);

  Timer? _debounce;
  Timer? _heroAutoSlideTimer;
  int _heroPageIndex = 0;
  List<Map<String, dynamic>> _campaigns = [];
  List<String> _categories = ['Semua'];

  String _selectedCategory = 'Semua';
  String _selectedPlatform = 'Semua';
  String _sortMode = 'Terbaru';
  bool _isGridView = true;
  String _searchKeyword = '';
  String _errorMessage = '';

  bool _isLoading = true;
  bool _isLoadingCategories = true;
  bool _isLoadingMore = false;
  bool _hasError = false;
  bool _isRequesting = false;

  int _currentPage = 0;
  int _lastPage = 1;
  int _requestSequence = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _startHeroAutoSlide();
    _fetchCategories();
    _fetchCampaigns(reset: true);
  }

  void _startHeroAutoSlide() {
    _heroAutoSlideTimer?.cancel();
    _heroAutoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || widget.isHome) return;
      final featuredCount = _visibleCampaigns.take(3).length;
      if (featuredCount < 2 || !_heroPageController.hasClients) return;

      final nextIndex = (_heroPageIndex + 1) % featuredCount;
      _heroPageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _heroAutoSlideTimer?.cancel();
    _heroPageController.dispose();
    _searchController.dispose();
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients || _isLoadingMore || _isRequesting) {
      return;
    }

    if (_scrollController.position.extentAfter < 360 &&
        _currentPage < _lastPage &&
        !_isLoading) {
      _fetchCampaigns();
    }
  }

  Future<void> _fetchCategories() async {
    try {
      final uri = Uri.parse(AppConfig.baseUrl + '/categories');
      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw const FormatException('Kategori tidak dapat dimuat.');
      }

      final dynamic decoded = jsonDecode(response.body);
      final List<dynamic> rawItems = decoded is List
          ? decoded
          : decoded is Map<String, dynamic> && decoded['data'] is List
              ? decoded['data'] as List<dynamic>
              : <dynamic>[];

      final categories = <String>['Semua'];
      for (final item in rawItems) {
        String? value;
        if (item is String) {
          value = item;
        } else if (item is Map) {
          value = (item['category'] ?? item['name'])?.toString();
        }

        if (value != null && value.trim().isNotEmpty) {
          categories.add(value.trim());
        }
      }

      if (!mounted) return;
      setState(() {
        _categories = categories.toSet().toList();
        _isLoadingCategories = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _categories = ['Semua'];
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _fetchCampaigns({bool reset = false}) async {
    if (!reset && (_isRequesting || _currentPage >= _lastPage)) return;

    final requestedPage = reset ? 1 : _currentPage + 1;
    final requestId = reset ? ++_requestSequence : _requestSequence;
    _isRequesting = true;
    if (reset) {
      _heroPageIndex = 0;
      if (_heroPageController.hasClients) {
        _heroPageController.jumpToPage(0);
      }
    }

    if (mounted) {
      setState(() {
        if (reset) {
          _isLoading = true;
          _hasError = false;
          _errorMessage = '';
        } else {
          _isLoadingMore = true;
        }
      });
    }

    try {
      final query = <String, String>{
        'category': _selectedCategory,
        'page': requestedPage.toString(),
        if (_searchKeyword.isNotEmpty) 'search': _searchKeyword,
      };

      final uri = Uri.parse(AppConfig.baseUrl + '/campaigns')
          .replace(queryParameters: query);
      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 25));

      if (response.statusCode != 200) {
        throw Exception(
          'Server mengembalikan status ' + response.statusCode.toString() + '.',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['data'] is! List) {
        throw const FormatException('Format data campaign tidak sesuai.');
      }

      final items = (decoded['data'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      final meta = decoded['meta'] is Map
          ? Map<String, dynamic>.from(decoded['meta'] as Map)
          : <String, dynamic>{};
      final lastPage = int.tryParse(meta['last_page']?.toString() ?? '') ?? 1;

      if (!mounted || requestId != _requestSequence) return;
      setState(() {
        if (reset) {
          _campaigns = items;
          _heroPageIndex = 0;
        } else {
          final existingIds = _campaigns.map((item) => item['id']).toSet();
          _campaigns.addAll(
            items.where((item) => !existingIds.contains(item['id'])),
          );
        }
        _currentPage = requestedPage;
        _lastPage = lastPage < 1 ? 1 : lastPage;
        _isLoading = false;
        _isLoadingMore = false;
        _hasError = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestSequence) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        if (reset || _campaigns.isEmpty) {
          _hasError = true;
          _errorMessage = error is TimeoutException
              ? 'Koneksi terlalu lama. Periksa jaringan lalu coba lagi.'
              : 'Campaign belum dapat dimuat. Periksa koneksi lalu coba lagi.';
        }
      });
    } finally {
      if (requestId == _requestSequence) {
        _isRequesting = false;
      }
    }
  }

  Future<void> _refreshCampaigns() async {
    await Future.wait([
      _fetchCategories(),
      _fetchCampaigns(reset: true),
    ]);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() => _searchKeyword = value.trim());
      _fetchCampaigns(reset: true);
    });
  }

  void _onCategorySelected(String category) {
    if (_selectedCategory == category) return;
    setState(() => _selectedCategory = category);
    _fetchCampaigns(reset: true);
  }

  void _clearFilters() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _searchKeyword = '';
      _selectedCategory = 'Semua';
    });
    _fetchCampaigns(reset: true);
  }

  void _openCampaign(Map<String, dynamic> campaign) {
    Navigator.push(
      context,
      SmoothRoute(page: JobDetailScreen(campaign: campaign)),
    );
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;
    return double.tryParse(value.toString()) ?? 0;
  }

  String _formatRupiah(num value) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  List<String> _platforms(Map<String, dynamic> campaign) {
    final value = campaign['platform'];
    if (value is List) {
      return value
          .map((item) => item.toString())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return [value.trim()];
    }
    return [];
  }

  Map<String, dynamic> _rules(Map<String, dynamic> campaign) {
    final value = campaign['rules'];
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {
        return {};
      }
    }
    return {};
  }

  Map<String, String> _rewardSummary(Map<String, dynamic> campaign) {
    final strategy = (campaign['distribution_strategy'] ?? '')
        .toString()
        .toLowerCase();

    if (strategy == 'cpm') {
      final rate = _toDouble(campaign['rate_per_view']);
      if (rate > 0) {
        return {
          'value': _formatRupiah(rate) + ' / view',
          'detail': 'Skema pembayaran berdasarkan views',
        };
      }
    }

    if (strategy == 'performance_tiered') {
      final tiersValue = _rules(campaign)['tiers'];
      if (tiersValue is List) {
        final tiers = tiersValue.whereType<Map>().map((tier) {
          return {
            'reward': _toDouble(tier['reward']),
            'views': _toDouble(tier['target_views']),
          };
        }).where((tier) => tier['reward']! > 0).toList();

        if (tiers.isNotEmpty) {
          tiers.sort((a, b) => a['reward']!.compareTo(b['reward']!));
          final highestReward = tiers.last['reward']!;
          final lowestTarget = tiers
              .where((tier) => tier['views']! > 0)
              .map((tier) => tier['views']!)
              .fold<double?>(null, (previous, value) {
                if (previous == null || value < previous) return value;
                return previous;
              });

          return {
            'value': tiers.length == 1
                ? _formatRupiah(highestReward)
                : 'Hingga ' + _formatRupiah(highestReward),
            'detail': lowestTarget == null
                ? 'Lihat ketentuan target di detail'
                : 'Target mulai ' +
                    NumberFormat('#,##0', 'id_ID').format(lowestTarget) +
                    ' views',
          };
        }
      }
    }

    return {
      'value': 'Lihat skema reward',
      'detail': 'Rincian tersedia di halaman detail campaign',
    };
  }

  String? _imageUrl(Map<String, dynamic> campaign) {
    final value = campaign['image_url'] ?? campaign['image_path'];
    if (value == null || value.toString().trim().isEmpty) return null;
    return AppConfig.fixImageUrl(value.toString());
  }

  Widget _imageFallback({double? iconSize}) {
    return Container(
      color: _surfaceElevated,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        color: _mutedText,
        size: iconSize ?? 34.sp,
      ),
    );
  }

  Widget _campaignImage(
    Map<String, dynamic> campaign, {
    BoxFit fit = BoxFit.cover,
  }) {
    final url = _imageUrl(campaign);
    if (url == null || url.isEmpty) return _imageFallback();

    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      placeholder: (context, url) => Shimmer.fromColors(
        baseColor: _surfaceElevated,
        highlightColor: const Color(0xFF34363D),
        child: Container(color: _surfaceElevated),
      ),
      errorWidget: (context, url, error) => _imageFallback(),
    );
  }

  String? _platformAsset(String platform) {
    final normalized = platform.toLowerCase().replaceAll(
      RegExp(r'[\s_-]+'),
      '',
    );

    if (normalized.contains('tiktok')) return 'assets/icons/tiktok.png';
    if (normalized.contains('instagram')) return 'assets/icons/instagram.png';
    if (normalized.contains('youtube')) return 'assets/icons/youtube.png';
    return null;
  }

  String _platformDisplayName(String platform) {
    final normalized = platform.toLowerCase().replaceAll(
      RegExp(r'[\s_-]+'),
      '',
    );

    if (normalized.contains('tiktok')) return 'TikTok';
    if (normalized.contains('instagram')) return 'Instagram Reels';
    if (normalized.contains('youtube')) return 'YouTube Shorts';
    return platform.isEmpty ? 'Platform' : platform;
  }

  Widget _platformChips(Map<String, dynamic> campaign, {bool compact = false}) {
    final platforms = _platforms(campaign);
    if (platforms.isEmpty) return const SizedBox.shrink();

    final iconSize = compact ? 13.w : 15.w;

    return Wrap(
      spacing: compact ? 6.w : 8.w,
      runSpacing: 5.h,
      children: platforms.map((platform) {
        final asset = _platformAsset(platform);
        final label = _platformDisplayName(platform);

        return Tooltip(
          message: label,
          child: Semantics(
            label: label,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4.r),
              child: asset == null
                  ? SizedBox(
                      width: iconSize,
                      height: iconSize,
                      child: Icon(
                        Icons.play_circle_outline_rounded,
                        color: Colors.white70,
                        size: iconSize,
                      ),
                    )
                  : Image.asset(
                      asset,
                      width: iconSize,
                      height: iconSize,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.play_circle_outline_rounded,
                        color: Colors.white70,
                        size: iconSize,
                      ),
                    ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _categoryBadge(String? category) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: _lime.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7.r),
        border: Border.all(color: _lime.withValues(alpha: 0.18)),
      ),
      child: Text(
        (category == null || category.isEmpty) ? 'Campaign' : category,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: _lime,
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _budgetProgress(Map<String, dynamic> campaign, {bool compact = false}) {
    final total = _toDouble(campaign['reward_amount']);
    final remaining = _toDouble(campaign['remaining_budget']);
    if (total <= 0) return const SizedBox.shrink();

    final progress = (remaining / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Budget tersisa',
              style: TextStyle(
                color: _mutedText,
                fontSize: compact ? 9.sp : 11.sp,
              ),
            ),
            Text(
              (progress * 100).round().toString() + '%',
              style: TextStyle(
                color: _lime,
                fontSize: compact ? 9.sp : 11.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 5.h : 7.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(16.r),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: compact ? 4.h : 6.h,
            backgroundColor: Colors.white.withValues(alpha: 0.09),
            valueColor: const AlwaysStoppedAnimation<Color>(_lime),
          ),
        ),
        SizedBox(height: compact ? 4.h : 6.h),
        Text(
          _formatRupiah(remaining),
          style: TextStyle(
            color: _primaryText,
            fontSize: compact ? 10.sp : 12.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBudgetProgress(Map<String, dynamic> campaign) {
    final totalBudget = _toDouble(campaign['reward_amount']);
    final remainingBudget = _toDouble(campaign['remaining_budget']);
    if (totalBudget <= 0) return const SizedBox.shrink();

    final remainingRatio = (remainingBudget / totalBudget).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'SISA BUDGET',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.76),
                fontSize: 8.5.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.45,
              ),
            ),
            const Spacer(),
            Text(
              (remainingRatio * 100).round().toString() + '%',
              style: TextStyle(
                color: _lime,
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        SizedBox(height: 4.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(20.r),
          child: LinearProgressIndicator(
            value: remainingRatio,
            minHeight: 5.h,
            backgroundColor: Colors.white.withValues(alpha: 0.22),
            valueColor: const AlwaysStoppedAnimation<Color>(_lime),
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          _formatRupiah(remainingBudget),
          style: TextStyle(
            color: Colors.white,
            fontSize: 10.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(Map<String, dynamic> campaign) {
    final reward = _rewardSummary(campaign);
    final title = (campaign['title'] ?? 'Campaign tanpa judul').toString();
    final company = (campaign['company_name'] ?? 'Publisher').toString();
    final deadline = (campaign['deadline_at'] ?? '').toString();
    final minViews = _toDouble(campaign['min_views']);
    final minViewsLabel = minViews > 0
        ? NumberFormat('#,##0', 'id_ID').format(minViews) + ' views'
        : 'Lihat ketentuan';
    final platforms = _platforms(campaign);

    return Container(
      height: 300.h,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19.r),
        border: Border.all(color: _lime.withValues(alpha: 0.20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openCampaign(campaign),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _campaignImage(campaign),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.24),
                      Colors.black.withValues(alpha: 0.48),
                      Colors.black.withValues(alpha: 0.94),
                    ],
                    stops: const [0.0, 0.34, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(12.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 9.w,
                            vertical: 5.h,
                          ),
                          decoration: BoxDecoration(
                            color: _lime,
                            borderRadius: BorderRadius.circular(7.r),
                          ),
                          child: Text(
                            'CAMPAIGN TERBARU',
                            style: TextStyle(
                              color: _background,
                              fontSize: 8.5.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.35,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: _categoryBadge(
                              campaign['category']?.toString(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (platforms.isNotEmpty) ...[
                      _platformChips(campaign, compact: true),
                      SizedBox(height: 4.h),
                    ],
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17.sp,
                        height: 1.08,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.42),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 5.h),
                    Row(
                      children: [
                        Icon(
                          Icons.business_outlined,
                          color: Colors.white.withValues(alpha: 0.72),
                          size: 11.sp,
                        ),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Text(
                            company,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (deadline.isNotEmpty && deadline != '-') ...[
                          SizedBox(width: 6.w),
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  color: Colors.white.withValues(alpha: 0.72),
                                  size: 10.sp,
                                ),
                                SizedBox(width: 3.w),
                                Flexible(
                                  child: Text(
                                    deadline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 8.5.sp,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(11.r),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SKEMA REWARD',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.70),
                                    fontSize: 8.sp,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.35,
                                  ),
                                ),
                                SizedBox(height: 3.h),
                                Text(
                                  reward['value']!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _lime,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  reward['detail']!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 8.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 39.h,
                            margin: EdgeInsets.symmetric(horizontal: 8.w),
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MIN. VIEWS',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.70),
                                    fontSize: 8.sp,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.35,
                                  ),
                                ),
                                SizedBox(height: 3.h),
                                Text(
                                  minViewsLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  minViews > 0
                                      ? 'Syarat minimum campaign'
                                      : 'Ketentuan di detail',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 8.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 7.h),
                    _buildHeroBudgetProgress(campaign),
                    SizedBox(height: 7.h),
                    SizedBox(
                      width: double.infinity,
                      height: 34.h,
                      child: ElevatedButton(
                        onPressed: () => _openCampaign(campaign),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _lime,
                          foregroundColor: _background,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Lihat Detail',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Icon(Icons.arrow_forward_rounded, size: 13.sp),
                          ],
                        ),
                      ),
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

  Widget _buildHeroCarousel(List<Map<String, dynamic>> campaigns) {
    if (campaigns.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 300.h,
          child: PageView.builder(
            controller: _heroPageController,
            itemCount: campaigns.length,
            onPageChanged: (index) {
              if (!mounted || _heroPageIndex == index) return;
              setState(() => _heroPageIndex = index);
            },
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(horizontal: 2.w),
              child: _buildHeroCard(campaigns[index]),
            ),
          ),
        ),
        if (campaigns.length > 1) ...[
          SizedBox(height: 9.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(campaigns.length, (index) {
              final selected = index == _heroPageIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: selected ? 18.w : 6.w,
                height: 6.h,
                margin: EdgeInsets.symmetric(horizontal: 3.w),
                decoration: BoxDecoration(
                  color: selected
                      ? _lime
                      : Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(20.r),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildGridCard(Map<String, dynamic> campaign) {
    final reward = _rewardSummary(campaign);
    final title = (campaign['title'] ?? 'Campaign tanpa judul').toString();
    final company = (campaign['company_name'] ?? 'Publisher').toString();

    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(15.r),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openCampaign(campaign),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15.r),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 100.h,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _campaignImage(campaign),
                    Positioned(
                      top: 9.h,
                      left: 9.w,
                      child: _categoryBadge(campaign['category']?.toString()),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 9.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _primaryText,
                          fontSize: 12.sp,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        company,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _mutedText, fontSize: 9.sp),
                      ),
                      SizedBox(height: 5.h),
                      _platformChips(campaign, compact: true),
                      const Spacer(),
                      Text(
                        reward['value']!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _lime,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        reward['detail']!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _secondaryText, fontSize: 8.5.sp),
                      ),
                      SizedBox(height: 6.h),
                      _budgetProgress(campaign, compact: true),
                      SizedBox(height: 6.h),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Lihat Detail',
                              style: TextStyle(
                                color: _primaryText,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: _lime,
                            size: 15.sp,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  List<Map<String, dynamic>> get _visibleCampaigns {
    final items = _campaigns.where((campaign) {
      if (_selectedPlatform == 'Semua') return true;
      return _platforms(campaign).any(
        (platform) => platform.toLowerCase() == _selectedPlatform.toLowerCase(),
      );
    }).toList();

    if (_sortMode == 'Budget campaign terbesar') {
      items.sort(
        (a, b) => _toDouble(b['reward_amount']).compareTo(
          _toDouble(a['reward_amount']),
        ),
      );
    } else if (_sortMode == 'Sisa budget terbesar') {
      items.sort(
        (a, b) => _toDouble(b['remaining_budget']).compareTo(
          _toDouble(a['remaining_budget']),
        ),
      );
    }
    // API sudah mengurutkan campaign berdasarkan created_at terbaru.
    return items;
  }

  Future<void> _showSortSheet() async {
    const options = [
      'Terbaru',
      'Budget campaign terbesar',
      'Sisa budget terbesar',
    ];
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Urutkan Campaign',
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 12.h),
              ...options.map(
                (option) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    option,
                    style: TextStyle(color: _primaryText, fontSize: 14.sp),
                  ),
                  trailing: _sortMode == option
                      ? const Icon(Icons.check_circle, color: _lime)
                      : Icon(Icons.circle_outlined, color: _mutedText),
                  onTap: () => Navigator.pop(sheetContext, option),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null && mounted) {
      setState(() => _sortMode = selected);
    }
  }

  Future<void> _showPlatformFilter() async {
    final platforms = <String>{
      'Semua',
      ..._campaigns.expand(_platforms).map(
        (platform) => platform.isEmpty
            ? 'Platform'
            : platform[0].toUpperCase() + platform.substring(1),
      ),
    }.toList();

    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter Platform',
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 12.h),
              ...platforms.map(
                (platform) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    platform == 'Semua' ? 'Semua Platform' : platform,
                    style: TextStyle(color: _primaryText, fontSize: 14.sp),
                  ),
                  trailing: _selectedPlatform.toLowerCase() ==
                          platform.toLowerCase()
                      ? const Icon(Icons.check_circle, color: _lime)
                      : Icon(Icons.circle_outlined, color: _mutedText),
                  onTap: () => Navigator.pop(sheetContext, platform),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null && mounted) {
      setState(() => _selectedPlatform = selected);
    }
  }

  Widget _buildHomeHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 14.h, 16.w, 14.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipkeoBrandLockup(
                  markWidth: 33.w,
                  markHeight: 20.h,
                  wordmarkWidth: 60.w,
                  wordmarkHeight: 20.h,
                  gap: 4.w,
                ),
                SizedBox(height: 4.h),
                Text(
                  'Temukan campaign dan mulai berkarya.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 10.5.sp,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang campaign',
            onPressed: _refreshCampaigns,
            icon: Icon(
              Icons.refresh_rounded,
              color: _secondaryText,
              size: 21.sp,
            ),
          ),
          if (widget.onShowNotification != null)
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: widget.onShowNotification,
              icon: Icon(
                Icons.notifications_none_rounded,
                color: _secondaryText,
                size: 21.sp,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHomeSearchControls() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 49.h,
              decoration: BoxDecoration(
                color: _surfaceElevated,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: TextStyle(color: _primaryText, fontSize: 13.sp),
                cursorColor: _lime,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari campaign...',
                  hintStyle: TextStyle(color: _mutedText, fontSize: 13.sp),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _secondaryText,
                    size: 21.sp,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                            setState(() {});
                          },
                          icon: Icon(
                            Icons.close_rounded,
                            color: _secondaryText,
                            size: 18.sp,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14.h),
                ),
              ),
            ),
          ),
          SizedBox(width: 9.w),
          _homeActionButton(
            icon: Icons.swap_vert_rounded,
            tooltip: 'Urutkan campaign',
            onTap: _showSortSheet,
          ),
        ],
      ),
    );
  }

  Widget _homeActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: _surfaceElevated,
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14.r),
          child: Container(
            width: 49.w,
            height: 49.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            child: Icon(icon, color: _primaryText, size: 21.sp),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeCategoryFilters() {
    if (_isLoadingCategories) {
      return SizedBox(
        height: 44.h,
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(color: _lime, strokeWidth: 2),
          ),
        ),
      );
    }

    return SizedBox(
      height: 44.h,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.only(left: 16.w, right: 8.w),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => SizedBox(width: 8.w),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final selected = category == _selectedCategory;
                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  onSelected: (_) => _onCategorySelected(category),
                  showCheckmark: false,
                  backgroundColor: _surfaceElevated,
                  selectedColor: _lime,
                  side: BorderSide(
                    color: selected
                        ? _lime
                        : Colors.white.withValues(alpha: 0.10),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  labelStyle: TextStyle(
                    color: selected ? _background : _secondaryText,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 9.w,
                    vertical: 5.h,
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: 16.w),
            child: _homeActionButton(
              icon: Icons.tune_rounded,
              tooltip: 'Filter platform',
              onTap: _showPlatformFilter,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListCard(Map<String, dynamic> campaign) {
    final reward = _rewardSummary(campaign);
    final title = (campaign['title'] ?? 'Campaign tanpa judul').toString();
    final company = (campaign['company_name'] ?? 'Publisher').toString();

    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(14.r),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openCampaign(campaign),
        child: Container(
          padding: EdgeInsets.all(9.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox(
                  width: 104.w,
                  height: 122.h,
                  child: _campaignImage(campaign),
                ),
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _categoryBadge(campaign['category']?.toString()),
                    SizedBox(height: 7.h),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _primaryText,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _mutedText, fontSize: 10.sp),
                    ),
                    SizedBox(height: 7.h),
                    Text(
                      reward['value']!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _lime,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    _platformChips(campaign, compact: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeEmptyState() {
    final hasFilter = _searchKeyword.isNotEmpty ||
        _selectedCategory != 'Semua' ||
        _selectedPlatform != 'Semua';

    return Center(
      child: Padding(
        padding: EdgeInsets.all(23.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.filter_alt_off_rounded, color: _mutedText, size: 46.sp),
            SizedBox(height: 14.h),
            Text(
              hasFilter ? 'Campaign tidak ditemukan' : 'Belum ada campaign aktif',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _primaryText,
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 7.h),
            Text(
              hasFilter
                  ? 'Coba ubah kata kunci atau filter campaign.'
                  : 'Campaign baru akan muncul di sini saat tersedia.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _secondaryText, fontSize: 13.sp),
            ),
            if (hasFilter) ...[
              SizedBox(height: 14.h),
              TextButton(
                onPressed: () {
                  setState(() => _selectedPlatform = 'Semua');
                  _clearFilters();
                },
                child: const Text(
                  'Hapus Filter',
                  style: TextStyle(color: _lime, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHomeCampaignResults() {
    if (_isLoading && _campaigns.isEmpty) return _buildLoadingState();
    if (_hasError && _campaigns.isEmpty) return _buildErrorState();

    final items = _visibleCampaigns;
    if (items.isEmpty) return _buildHomeEmptyState();

    final featuredCampaign = items.first;
    final otherCampaigns = items.skip(1).toList();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isNarrow = screenWidth < 360;

    return RefreshIndicator(
      onRefresh: _refreshCampaigns,
      color: _lime,
      backgroundColor: _surface,
      child: ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 13.h, 16.w, 28.h),
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
                decoration: BoxDecoration(
                  color: _lime,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  'CAMPAIGN PILIHAN',
                  style: TextStyle(
                    color: _background,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 9.h),
          _buildHeroCard(featuredCampaign),
          if (otherCampaigns.isNotEmpty) ...[
            SizedBox(height: 22.h),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jelajahi Campaign',
                        style: TextStyle(
                          color: _primaryText,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        '${items.length} campaign tersedia',
                        style: TextStyle(color: _mutedText, fontSize: 11.sp),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(3.w),
                  decoration: BoxDecoration(
                    color: _surfaceElevated,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      _viewModeButton(
                        icon: Icons.view_agenda_outlined,
                        selected: !_isGridView,
                        onTap: () => setState(() => _isGridView = false),
                      ),
                      _viewModeButton(
                        icon: Icons.grid_view_rounded,
                        selected: _isGridView,
                        onTap: () => setState(() => _isGridView = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            if (_isGridView)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: otherCampaigns.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isNarrow ? 1 : 2,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 12.h,
                  mainAxisExtent: isNarrow ? 295.h : 325.h,
                ),
                itemBuilder: (context, index) =>
                    _buildGridCard(otherCampaigns[index]),
              )
            else
              ...otherCampaigns.map(
                (campaign) => Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: _buildListCard(campaign),
                ),
              ),
          ],
          if (_isLoadingMore)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 18.h),
              child: const Center(
                child: CircularProgressIndicator(color: _lime, strokeWidth: 2),
              ),
            ),
        ],
      ),
    );
  }

  Widget _viewModeButton({
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        width: 34.w,
        height: 32.h,
        decoration: BoxDecoration(
          color: selected ? _lime : Colors.transparent,
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Icon(
          icon,
          color: selected ? _background : _secondaryText,
          size: 18.sp,
        ),
      ),
    );
  }

  Widget _buildCampaignResults() {
    if (widget.isHome) return _buildHomeCampaignResults();

    if (_isLoading && _campaigns.isEmpty) {
      return _buildLoadingState();
    }
    if (_hasError && _campaigns.isEmpty) {
      return _buildErrorState();
    }

    final items = _visibleCampaigns;
    if (items.isEmpty) {
      return _buildEmptyState();
    }

    final featuredCampaigns = items.take(3).toList();
    final otherCampaigns = items.skip(featuredCampaigns.length).toList();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isNarrow = screenWidth < 360;

    return RefreshIndicator(
      onRefresh: _refreshCampaigns,
      color: _lime,
      backgroundColor: _surface,
      child: ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 28.h),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Campaign Pilihan',
                style: TextStyle(
                  color: _primaryText,
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                featuredCampaigns.length.toString() + ' campaign',
                style: TextStyle(color: _mutedText, fontSize: 10.sp),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          _buildHeroCarousel(featuredCampaigns),
          if (otherCampaigns.isNotEmpty) ...[
            SizedBox(height: 20.h),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jelajahi Campaign',
                        style: TextStyle(
                          color: _primaryText,
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        items.length.toString() + ' campaign tersedia',
                        style: TextStyle(color: _mutedText, fontSize: 10.5.sp),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(3.w),
                  decoration: BoxDecoration(
                    color: _surfaceElevated,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      _viewModeButton(
                        icon: Icons.view_agenda_outlined,
                        selected: !_isGridView,
                        onTap: () => setState(() => _isGridView = false),
                      ),
                      _viewModeButton(
                        icon: Icons.grid_view_rounded,
                        selected: _isGridView,
                        onTap: () => setState(() => _isGridView = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 11.h),
            if (_isGridView)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: otherCampaigns.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isNarrow ? 1 : 2,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 12.h,
                  mainAxisExtent: isNarrow ? 285.h : 315.h,
                ),
                itemBuilder: (context, index) =>
                    _buildGridCard(otherCampaigns[index]),
              )
            else
              ...otherCampaigns.map(
                (campaign) => Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: _buildListCard(campaign),
                ),
              ),
          ],
          if (_isLoadingMore)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 18.h),
              child: const Center(
                child: CircularProgressIndicator(color: _lime, strokeWidth: 2),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Shimmer.fromColors(
      baseColor: _surface,
      highlightColor: const Color(0xFF30333A),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16.w),
        children: [
          Container(
            height: 310.h,
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(18.r),
            ),
          ),
          SizedBox(height: 18.h),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 230.h,
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(15.r),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Container(
                  height: 230.h,
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(15.r),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(23.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, color: _mutedText, size: 44.sp),
            SizedBox(height: 14.h),
            Text(
              'Campaign belum dapat dimuat',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _primaryText,
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 7.h),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(color: _secondaryText, fontSize: 13.sp),
            ),
            SizedBox(height: 18.h),
            ElevatedButton(
              onPressed: () => _fetchCampaigns(reset: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _lime,
                foregroundColor: _background,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasFilter = _searchKeyword.isNotEmpty || _selectedCategory != 'Semua';
    return Center(
      child: Padding(
        padding: EdgeInsets.all(23.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.campaign_outlined, color: _mutedText, size: 48.sp),
            SizedBox(height: 14.h),
            Text(
              hasFilter ? 'Campaign tidak ditemukan' : 'Belum ada campaign aktif',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _primaryText,
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 7.h),
            Text(
              hasFilter
                  ? 'Coba kata kunci atau kategori lainnya.'
                  : 'Campaign baru akan muncul di halaman ini saat tersedia.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _secondaryText, fontSize: 13.sp),
            ),
            if (hasFilter) ...[
              SizedBox(height: 16.h),
              TextButton(
                onPressed: _clearFilters,
                child: const Text(
                  'Hapus Filter',
                  style: TextStyle(color: _lime, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    if (_isLoadingCategories) {
      return SizedBox(
        height: 38.h,
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(color: _lime, strokeWidth: 2),
          ),
        ),
      );
    }

    return SizedBox(
      height: 40.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = category == _selectedCategory;
          return ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) => _onCategorySelected(category),
            showCheckmark: false,
            backgroundColor: _surfaceElevated,
            selectedColor: _lime,
            side: BorderSide(
              color: selected ? _lime : Colors.white.withValues(alpha: 0.08),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.r),
            ),
            labelStyle: TextStyle(
              color: selected ? _background : _secondaryText,
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
            ),
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isHome) ...[
              _buildHomeHeader(),
              _buildHomeSearchControls(),
              SizedBox(height: 12.h),
              _buildHomeCategoryFilters(),
            ] else ...[
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 15.h, 16.w, 15.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Campaign',
                            style: TextStyle(
                              color: _primaryText,
                              fontSize: 24.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            'Temukan campaign dan mulai berkarya.',
                            style: TextStyle(
                              color: _secondaryText,
                              fontSize: 11.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Muat ulang campaign',
                      onPressed: _refreshCampaigns,
                      icon: Icon(
                        Icons.refresh_rounded,
                        color: _secondaryText,
                        size: 22.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Container(
                  height: 49.h,
                  decoration: BoxDecoration(
                    color: _surfaceElevated,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: TextStyle(color: _primaryText, fontSize: 12.sp),
                    cursorColor: _lime,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari campaign...',
                      hintStyle: TextStyle(color: _mutedText, fontSize: 13.sp),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: _secondaryText,
                        size: 21.sp,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                                setState(() {});
                              },
                              icon: Icon(
                                Icons.close_rounded,
                                color: _secondaryText,
                                size: 18.sp,
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14.h),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              _buildCategoryFilters(),
              SizedBox(height: 8.h),
            ],
            Expanded(child: _buildCampaignResults()),
          ],
        ),
      ),
    );
  }
}
