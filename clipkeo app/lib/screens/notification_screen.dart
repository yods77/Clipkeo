import 'dart:convert';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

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
  static const Color _background = Color(0xFF0D0C0B);
  static const Color _card = Color(0xFF181716);
  static const Color _border = Color(0xFF302D2A);
  static const Color _muted = Color(0xFFAAA6A2);
  static const Color _orange = Color(0xFFFF642D);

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
          style: TextStyle(color: _muted, height: 1.45),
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
              style: TextStyle(color: _orange, fontWeight: FontWeight.w800),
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
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
              child: Row(
                children: [
                  _headerButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: widget.onBack,
                    iconSize: 20.sp,
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Text(
                      'Notifikasi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21.sp,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.35,
                      ),
                    ),
                  ),
                  _headerButton(
                    icon: Icons.done_all_rounded,
                    onTap: _markAllAsRead,
                    iconSize: 24.sp,
                    iconColor: _orange,
                    tooltip: 'Tandai semua sudah dibaca',
                  ),
                  SizedBox(width: 10.w),
                  _headerButton(
                    icon: Icons.delete_outline_rounded,
                    onTap: _confirmDeleteAll,
                    iconSize: 23.sp,
                    tooltip: 'Hapus semua notifikasi',
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
            SizedBox(
              height: 48.h,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => SizedBox(width: 9.w),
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
        color: const Color(0xFF151413),
        borderRadius: BorderRadius.circular(19.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19.r),
          child: Container(
            width: 54.w,
            height: 54.w,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19.r),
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
      color: selected ? const Color(0xFFF5F3F1) : const Color(0xFF151413),
      borderRadius: BorderRadius.circular(15.r),
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = filter),
        borderRadius: BorderRadius.circular(15.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15.r),
            border: Border.all(
              color: selected ? const Color(0xFFF5F3F1) : _border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                filter,
                style: TextStyle(
                  color: selected ? _background : Colors.white,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (filter != 'Semua' && unread > 0) ...[
                SizedBox(width: 8.w),
                Container(
                  constraints: BoxConstraints(minWidth: 20.w, minHeight: 20.w),
                  padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: _orange,
                    borderRadius: BorderRadius.circular(7.r),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    unread > 99 ? '99+' : unread.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.sp,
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
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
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
      color: _orange,
      backgroundColor: _card,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 24.h),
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

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(23.r),
        border: Border.all(
          color: isRead ? _border : const Color(0xFF3A302B),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(23.r),
        child: InkWell(
          onTap: id.isEmpty ? null : () => _markAsRead(id),
          borderRadius: BorderRadius.circular(23.r),
          child: Padding(
            padding: EdgeInsets.fromLTRB(17.w, 17.h, 17.w, 15.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38.w,
                      height: 38.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFF302017),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        _iconFor(category),
                        color: _orange,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(width: 11.w),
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
                                fontSize: 11.5.sp,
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
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isRead) ...[
                      SizedBox(width: 8.w),
                      Container(
                        width: 9.w,
                        height: 9.w,
                        decoration: const BoxDecoration(
                          color: _orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w900,
                    height: 1.25,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  message,
                  style: TextStyle(
                    color: const Color(0xFFD0CCCA),
                    fontSize: 13.sp,
                    height: 1.42,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 15.h),
                Divider(height: 1, thickness: 1, color: const Color(0xFF302D2A)),
                SizedBox(height: 11.h),
                InkWell(
                  onTap: () {
                    if (id.isNotEmpty) _markAsRead(id);
                    _openCategory(category);
                  },
                  borderRadius: BorderRadius.circular(8.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _actionLabel(category),
                            style: TextStyle(
                              color: const Color(0xFFFF9A70),
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: const Color(0xFFFF9A70),
                          size: 22.sp,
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
                width: 76.w,
                height: 76.w,
                decoration: const BoxDecoration(
                  color: Color(0xFF211B17),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: _orange,
                  size: 36.sp,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 7.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _muted,
                  fontSize: 13.sp,
                  height: 1.45,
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
        margin: EdgeInsets.only(bottom: 14.h),
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(23.r),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFF302D2A),
                    borderRadius: BorderRadius.circular(12.r),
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
            SizedBox(height: 16.h),
            Container(
              width: 190.w,
              height: 15.h,
              decoration: BoxDecoration(
                color: const Color(0xFF302D2A),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            SizedBox(height: 10.h),
            Container(
              width: double.infinity,
              height: 12.h,
              decoration: BoxDecoration(
                color: const Color(0xFF302D2A),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              width: 220.w,
              height: 12.h,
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
              height: 12.h,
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
