import 'dart:convert';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import 'withdrawal_detail_screen.dart';

class NotificationScreen extends StatefulWidget {
  final VoidCallback onBack;

  const NotificationScreen({
    super.key,
    required this.onBack,
  });

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  static const Color _background = Color(0xFF0B0B0B);
  static const Color _card = Color(0xFF171717);
  static const Color _border = Color(0xFF2D2D2D);
  static const Color _muted = Color(0xFF9E9E9E);
  static const Color _accent = Color(0xFFC8FF00);

  static const List<String> _filters = [
    'Semua',
    'Submission',
    'Saldo',
    'Kampanye',
    'Info',
  ];

  List<dynamic>? _notifications;
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<String?> _authToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> _fetchNotifications() async {
    if (mounted) setState(() => _notifications = null);

    try {
      final token = await _authToken();
      if (token == null || token.isEmpty) {
        if (mounted) setState(() => _notifications = []);
        return;
      }

      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/notifications'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final payload = jsonDecode(response.body);
        final data = payload is Map ? payload['data'] : null;
        if (mounted) {
          setState(() {
            _notifications = data is List ? data : [];
          });
        }
      } else {
        if (mounted) setState(() => _notifications = []);
        _showMessage('Notifikasi gagal dimuat. Coba lagi.');
      }
    } catch (error) {
      debugPrint('Error fetch notifications: $error');
      if (mounted) {
        setState(() => _notifications = []);
        _showMessage('Koneksi bermasalah saat memuat notifikasi.');
      }
    }
  }

  String _categoryFor(dynamic rawNotification) {
    final notification = rawNotification is Map
        ? Map<String, dynamic>.from(rawNotification)
        : <String, dynamic>{};
    final type = (notification['type'] ?? 'info').toString().toLowerCase();

    if (type.contains('submission')) return 'Submission';
    if (type.contains('deposit') ||
        type.contains('withdraw') ||
        type.contains('wallet') ||
        type.contains('money') ||
        type.contains('transaction')) {
      return 'Saldo';
    }
    if (type.contains('campaign') ||
        type.contains('bounty') ||
        type.contains('mission')) {
      return 'Kampanye';
    }
    return 'Info';
  }

  int _unreadCount([String? category]) {
    if (_notifications == null) return 0;

    return _notifications!.where((item) {
      final notification = item is Map
          ? Map<String, dynamic>.from(item)
          : <String, dynamic>{};
      final isUnread = notification['is_read'] != true;
      final matchesCategory =
          category == null || category == 'Semua' || _categoryFor(item) == category;
      return isUnread && matchesCategory;
    }).length;
  }

  List<dynamic> get _visibleNotifications {
    if (_notifications == null) return [];
    if (_selectedFilter == 'Semua') return _notifications!;
    return _notifications!
        .where((item) => _categoryFor(item) == _selectedFilter)
        .toList();
  }

  Future<void> _markAsRead(String id) async {
    if (_notifications == null) return;

    final index = _notifications!.indexWhere(
      (item) => item is Map && item['id'].toString() == id,
    );
    if (index < 0 || _notifications![index]['is_read'] == true) return;

    setState(() {
      _notifications![index]['is_read'] = true;
    });

    try {
      final token = await _authToken();
      if (token == null) throw Exception('Token autentikasi tidak tersedia.');

      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/notifications/$id/read'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Gagal menandai notifikasi sebagai dibaca.');
      }
    } catch (error) {
      debugPrint('Mark notification as read failed: $error');
      if (mounted && index < _notifications!.length) {
        setState(() {
          _notifications![index]['is_read'] = false;
        });
        _showMessage('Status notifikasi belum berhasil diperbarui.');
      }
    }
  }

  Future<void> _openNotification(
    Map<String, dynamic> notification,
  ) async {
    final notificationId = (notification['id'] ?? '').toString();
    if (notificationId.isNotEmpty) {
      await _markAsRead(notificationId);
    }

    final type = (notification['type'] ?? '').toString().toLowerCase();
    final withdrawalId = int.tryParse(
      notification['data_id']?.toString() ?? '',
    );

    if (type.contains('withdrawal')) {
      if (withdrawalId == null) {
        _showMessage(
          'Detail notifikasi lama belum tersedia. Silakan buka transaksi dari riwayat Dompet.',
        );
        return;
      }

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => WithdrawalDetailScreen(withdrawalId: withdrawalId),
        ),
      );
      if (mounted) await _fetchNotifications();
    }
  }

  Future<void> _markAllAsRead() async {
    if (_notifications == null || _unreadCount() == 0) return;

    try {
      final token = await _authToken();
      if (token == null) throw Exception('Token autentikasi tidak tersedia.');

      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/notifications/read-all'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Gagal menandai semua notifikasi.');
      }

      if (mounted) {
        setState(() {
          for (final notification in _notifications!) {
            notification['is_read'] = true;
          }
        });
        _showMessage('Semua notifikasi sudah ditandai dibaca.');
      }
    } catch (error) {
      debugPrint('Mark all notifications failed: $error');
      _showMessage('Gagal memperbarui status notifikasi.');
    }
  }

  Future<void> _confirmDeleteAll() async {
    if (_notifications == null || _notifications!.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.r),
          side: const BorderSide(color: _border),
        ),
        title: const Text(
          'Hapus semua notifikasi?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Semua notifikasi di akun ini akan dihapus dan tidak dapat dipulihkan.',
          style: TextStyle(color: _muted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal', style: TextStyle(color: _muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: _accent, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final token = await _authToken();
      if (token == null) throw Exception('Token autentikasi tidak tersedia.');

      final response = await http.delete(
        Uri.parse('${AppConfig.baseUrl}/notifications'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Gagal menghapus notifikasi.');
      }

      if (mounted) {
        setState(() {
          _notifications = [];
          _selectedFilter = 'Semua';
        });
        _showMessage('Semua notifikasi berhasil dihapus.');
      }
    } catch (error) {
      debugPrint('Delete all notifications failed: $error');
      _showMessage('Notifikasi gagal dihapus. Coba lagi.');
    }
  }

  void _openCategory(String category) {
    setState(() => _selectedFilter = category);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFF24211F),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  IconData _iconFor(String category) {
    switch (category) {
      case 'Kampanye':
        return Icons.campaign_rounded;
      case 'Submission':
        return Icons.bolt_rounded;
      case 'Saldo':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _metaLabelFor(Map<String, dynamic> notification) {
    final type = (notification['type'] ?? '').toString().toLowerCase();

    if (type == 'new_bounty_available' || type == 'bounty_created') {
      return 'Kampanye baru';
    }

    switch (_categoryFor(notification)) {
      case 'Submission':
        return 'Aktivitas submission';
      case 'Saldo':
        return 'Aktivitas saldo';
      case 'Kampanye':
        return 'Aktivitas kampanye';
      default:
        return 'Informasi';
    }
  }

  String _actionLabel(String category) {
    switch (category) {
      case 'Kampanye':
        return 'Lihat kampanye';
      case 'Submission':
        return 'Lihat submission';
      case 'Saldo':
        return 'Lihat saldo';
      default:
        return 'Lihat semua';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
              child: Row(
                children: [
                  _headerButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: widget.onBack,
                    iconSize: 18.sp,
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Text(
                      'Notifikasi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19.sp,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.35,
                      ),
                    ),
                  ),
                  _headerButton(
                    icon: Icons.done_all_rounded,
                    onTap: _markAllAsRead,
                    iconSize: 20.sp,
                    iconColor: _accent,
                    tooltip: 'Tandai semua sudah dibaca',
                  ),
                  SizedBox(width: 10.w),
                  _headerButton(
                    icon: Icons.delete_outline_rounded,
                    onTap: _confirmDeleteAll,
                    iconSize: 19.sp,
                    tooltip: 'Hapus semua notifikasi',
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            SizedBox(
              height: 40.h,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => SizedBox(width: 7.w),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  return _buildFilterChip(filter);
                },
              ),
            ),
            SizedBox(height: 10.h),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _headerButton({
    required IconData icon,
    required VoidCallback onTap,
    required double iconSize,
    Color iconColor = _muted,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.r),
          child: Container(
            width: 46.w,
            height: 46.w,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: _border),
            ),
            child: Icon(icon, color: iconColor, size: iconSize),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String filter) {
    final selected = _selectedFilter == filter;
    final unread = _unreadCount(filter);

    return Material(
      color: selected ? _accent : const Color(0xFF141414),
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = filter),
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: selected ? _accent : _border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                filter,
                style: TextStyle(
                  color: selected ? _background : Colors.white,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (filter != 'Semua' && unread > 0) ...[
                SizedBox(width: 6.w),
                Container(
                  constraints: BoxConstraints(minWidth: 18.w, minHeight: 18.w),
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: _accent,
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    unread > 99 ? '99+' : unread.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_notifications == null) {
      return ListView.builder(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 18.h),
        itemCount: 5,
        itemBuilder: (_, __) => _buildSkeletonItem(),
      );
    }

    if (_notifications!.isEmpty) {
      return _buildEmptyState(
        title: 'Belum ada notifikasi',
        message: 'Aktivitas terbaru akunmu akan muncul di sini.',
      );
    }

    final visible = _visibleNotifications;
    if (visible.isEmpty) {
      return _buildEmptyState(
        title: 'Tidak ada notifikasi',
        message: 'Belum ada notifikasi pada kategori $_selectedFilter.',
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchNotifications,
      color: _accent,
      backgroundColor: _card,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 18.h),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final notification = Map<String, dynamic>.from(visible[index] as Map);
          return FadeInUp(
            duration: const Duration(milliseconds: 260),
            delay: Duration(milliseconds: index * 25),
            child: _buildNotificationCard(notification),
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    final id = (notification['id'] ?? '').toString();
    final category = _categoryFor(notification);
    final isRead = notification['is_read'] == true;
    final title = (notification['title'] ?? 'Info').toString();
    final message = (notification['message'] ?? '-').toString();
    final createdAt = (notification['created_at'] ?? '').toString();
    final isWithdrawalNotification =
        (notification['type'] ?? '').toString().toLowerCase().contains('withdrawal');

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isRead ? _border : const Color(0xFF394500),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18.r),
        child: InkWell(
          onTap: id.isEmpty ? null : () => _openNotification(notification),
          borderRadius: BorderRadius.circular(18.r),
          child: Padding(
            padding: EdgeInsets.fromLTRB(13.w, 12.h, 13.w, 11.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFF202A00),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        _iconFor(category),
                        color: _accent,
                        size: 17.sp,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              _metaLabelFor(notification),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _muted,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6.w),
                            child: Container(
                              width: 3.w,
                              height: 3.w,
                              decoration: const BoxDecoration(
                                color: _muted,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              createdAt,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _muted,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isRead) ...[
                      SizedBox(width: 6.w),
                      Container(
                        width: 7.w,
                        height: 7.w,
                        decoration: const BoxDecoration(
                          color: _accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 8.h),
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w900,
                    height: 1.25,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  message,
                  style: TextStyle(
                    color: const Color(0xFFD0CCCA),
                    fontSize: 11.5.sp,
                    height: 1.38,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 10.h),
                Divider(height: 1, thickness: 1, color: _border),
                SizedBox(height: 7.h),
                InkWell(
                  onTap: () {
                    if (isWithdrawalNotification) {
                      _openNotification(notification);
                    } else {
                      if (id.isNotEmpty) _markAsRead(id);
                      _openCategory(category);
                    }
                  },
                  borderRadius: BorderRadius.circular(8.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isWithdrawalNotification
                                ? 'Lihat detail penarikan'
                                : _actionLabel(category),
                            style: TextStyle(
                              color: _accent,
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: _accent,
                          size: 18.sp,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String message,
  }) {
    return Center(
      child: FadeInUp(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64.w,
                height: 64.w,
                decoration: const BoxDecoration(
                  color: Color(0xFF211B17),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: _accent,
                  size: 30.sp,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 7.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _muted,
                  fontSize: 11.5.sp,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonItem() {
    return Pulse(
      infinite: true,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.all(13.w),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32.w,
                  height: 32.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFF302D2A),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                SizedBox(width: 12.w),
                Container(
                  width: 150.w,
                  height: 11.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFF302D2A),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Container(
              width: 190.w,
              height: 13.h,
              decoration: BoxDecoration(
                color: const Color(0xFF302D2A),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            SizedBox(height: 10.h),
            Container(
              width: double.infinity,
              height: 10.h,
              decoration: BoxDecoration(
                color: const Color(0xFF302D2A),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              width: 220.w,
              height: 10.h,
              decoration: BoxDecoration(
                color: const Color(0xFF302D2A),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            SizedBox(height: 18.h),
            Container(
              width: double.infinity,
              height: 1,
              color: _border,
            ),
            SizedBox(height: 14.h),
            Container(
              width: 100.w,
              height: 10.h,
              decoration: BoxDecoration(
                color: const Color(0xFF302D2A),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
