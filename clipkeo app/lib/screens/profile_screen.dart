import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:animate_do/animate_do.dart';
import 'package:intl/intl.dart';
import 'login_screen.dart';
import '../config.dart';
import '../widgets/clipkeo_brand_lockup.dart';

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - 3) / 2;
    const dashCount = 34;
    final step = (2 * math.pi) / dashCount;
    final dashSweep = step * 0.56;
    final bounds = Rect.fromCircle(center: center, radius: radius);

    for (var i = 0; i < dashCount; i++) {
      final startAngle = -math.pi / 2 + (step * i);
      canvas.drawArc(bounds, startAngle, dashSweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onShowNotification;

  const ProfileScreen({super.key, this.onShowNotification});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // --- VARIABLES ---
  // 🔥 FIX 1: Hapus variabel ganda. Kita pakai _isLoading saja.
  bool _isLoading = true;

  // Controllers
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final TextEditingController _tiktokController = TextEditingController();
  final TextEditingController _instaController = TextEditingController();
  final TextEditingController _youtubeController = TextEditingController();

  final TextEditingController _bankNumController = TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();
  final List<String> _bankList = [
    "BCA", "BRI", "Mandiri", "BNI", "BSI", "CIMB Niaga",
    "Permata", "Danamon", "Bank Jago", "SeaBank",
    "Dana", "OVO", "GoPay", "ShopeePay", // Tambah E-Wallet jika perlu
  ];
  String _selectedBank = "BCA"; // Default awal

  String _getBankLogoPath(String bankName) {
    String name = bankName.toLowerCase();

    if (name.contains("bca")) return "assets/banks/bca.png";
    if (name.contains("bri")) return "assets/banks/bri.png";
    if (name.contains("mandiri")) return "assets/banks/mandiri.png";
    if (name.contains("bni")) return "assets/banks/bni.png";
    if (name.contains("cimb")) return "assets/banks/cimb.png";
    if (name.contains("bsi")) return "assets/banks/bsi.png";
    if (name.contains("danamon")) return "assets/banks/danamon.png";
    if (name.contains("permata")) return "assets/banks/permata.png";
    if (name.contains("jago")) return "assets/banks/jago.png";
    if (name.contains("sea")) return "assets/banks/seabank.png";
    if (name.contains("dana")) return "assets/banks/dana.png";
    if (name.contains("ovo")) return "assets/banks/ovo.png";
    if (name.contains("gopay")) return "assets/banks/gopay.png";
    if (name.contains("shopee")) return "assets/banks/shopeepay.png";

    return "";
  }

  // Data Display
  String displayName = "";
  String displayUsername = "";
  String displayEmail = "";
  String? avatarUrl;
  String role = "Clipper";

  Map<String, dynamic> _creatorStats = {};
  Map<String, dynamic> _walletStats = {};
  bool _isWalletStatsLoading = true;
  List<dynamic> _recentActivities = [];
  bool _isStatsLoading = true;
  bool _isActivitiesLoading = true;

  // Colors
  final Color neonGreen = const Color(0xFFC8FF00);

  @override
  void initState() {
    super.initState();
    fetchProfileData();
    _fetchCreatorStats();
    _fetchWalletSummary();
    _fetchRecentActivities();
  }

  // --- FUNGSI AMBIL DATA PROFILE (SUDAH DIPERBAIKI) ---
  Future<void> fetchProfileData() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      final url = Uri.parse('${AppConfig.baseUrl}/user');

      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );


      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final user = json['data'] ?? json;

        if (mounted) {
          setState(() {
            // 1. DATA UTAMA
            displayName = user['name'] ?? "No Name";
            displayUsername = user['username'] ?? "@username";
            displayEmail = user['email'] ?? "-";
            role = user['role'] ?? "Clipper";

            // 2. 🔥 FOTO PROFIL (FIX: Tambahkan 'avatar_url')
            // JSON Bosku pakai 'avatar_url', jadi kita prioritas ambil itu
            String? rawPhoto =
                user['avatar_url'] ??
                user['avatar'] ??
                user['profile_photo_url'] ??
                user['image'];

            // Perbaiki URL Foto (Tambah http://... jika cuma path)
            avatarUrl = AppConfig.fixImageUrl(rawPhoto);

            // 3. FILL FORM DATA PRIBADI
            _nameController.text = user['name'] ?? "";
            _usernameController.text = user['username'] ?? "";
            _emailController.text = user['email'] ?? "";
            _phoneController.text = user['phone_number'] ?? user['phone'] ?? "";

            // 4. SOSMED (Tetap kita pasang jaring, jaga-jaga kalau Backend diperbaiki)
            _tiktokController.text =
                user['tiktok'] ??
                user['social_tiktok'] ??
                user['tiktok_id'] ??
                "";
            _instaController.text =
                user['instagram'] ??
                user['social_instagram'] ??
                user['instagram_id'] ??
                "";
            _youtubeController.text =
                user['youtube'] ??
                user['social_youtube'] ??
                user['youtube_id'] ??
                "";

            // 5. BANK INFO
            String? bankDb =
                user['bank_name'] ?? user['bank']; // Ambil dari API

            if (bankDb != null && _bankList.contains(bankDb)) {
              _selectedBank = bankDb; // Jika ada di list, pakai itu
            } else {
              // FALBACK PENTING:
              // Kalau bank di DB aneh-aneh (misal "Bank BCA" padahal list kita cuma "BCA"),
              // Atau kalau user belum punya bank,
              // KITA PAKSA PILIH YANG PERTAMA DI LIST (Default BCA) AGAR TIDAK CRASH.
              _selectedBank = _bankList.first;
            }
            _bankNameController.text =
                user['account_name'] ?? user['bank_account_name'] ?? "";
            _bankNumController.text =
                user['account_number'] ?? user['bank_number'] ?? "";

            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
    );

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });

      // 🔥 PANGGIL FUNGSI UPLOAD DI SINI
      _uploadProfilePicture();
    }
  }

  Future<void> _uploadProfilePicture() async {
    if (_imageFile == null) return;

    setState(() => _isLoading = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      // 1. Siapkan Request Multipart
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.baseUrl}/profile/update-avatar'),
      );

      // 2. Tambahkan Header Authorization
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      // 3. Tambahkan File (Key 'avatar' harus sama dengan di Laravel)
      request.files.add(
        await http.MultipartFile.fromPath('avatar', _imageFile!.path),
      );

      // 4. Kirim Request
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);


      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);

        setState(() {
          // Update avatarUrl dengan URL baru dari server agar UI berubah permanen
          avatarUrl = AppConfig.fixImageUrl(json['avatar_url']);
          _imageFile = null; // Bersihkan temporary file
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Foto profil berhasil diperbarui!")),
        );
      } else {
        throw Exception("Gagal upload: ${response.statusCode}");
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Gagal mengunggah foto: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProfile() async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('token');

    try {
      final response = await http.post(
        Uri.parse(
          '${AppConfig.baseUrl}/profile/update',
        ), // Pastikan route update benar
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: {
          'name': _nameController.text,
          'username': _usernameController.text,
          'email': _emailController.text,
          'phone_number': _phoneController.text,
          'social_tiktok': _tiktokController.text,
          'social_instagram': _instaController.text,
          'social_youtube': _youtubeController.text,
          'bank_name': _selectedBank,
          'account_number': _bankNumController.text,
          'account_name': _bankNameController.text,
        },
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profil Berhasil Disimpan!")),
        );
        fetchProfileData();
      }
    } catch (_) {
    }
  }

  // --- FUNGSI LOGOUT AMAN (SERVER + LOCAL) ---
  Future<void> _doLogout(BuildContext context) async {
    // 1. Tampilkan Loading (Opsional, biar user tau sedang proses)
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      // 2. TEMBAK API LOGOUT KE LARAVEL
      // Kita lakukan ini SEBELUM menghapus data di HP
      if (token != null) {
        final url = Uri.parse('${AppConfig.baseUrl}/logout');

        // Kita pakai try-catch di dalam sini,
        // supaya kalau internet mati, user TETAP BISA logout lokal (Force Logout)
        try {
          await http.post(
            url,
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          );
        } catch (_) {
        }
      }

      // 3. HAPUS DATA LOKAL (BERSIH TOTAL)
      await prefs.clear();
      // Atau kalau mau spesifik:
      // await prefs.remove('token');
      // await prefs.remove('user');

      // 4. PINDAH KE LOGIN SCREEN
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false, // Hapus semua history halaman sebelumnya
        );
      }
    } catch (_) {
      // Safety Net: Kalau error parah, tetap paksa pindah ke login
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D0F),
        body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refreshProfile,
          color: neonGreen,
          backgroundColor: const Color(0xFF202020),
          child: _isLoading
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.65,
                      child: Center(
                        child: CircularProgressIndicator(color: neonGreen),
                      ),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: 22.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header gradient dibuat full-width, bukan card.
                      _buildProfileHeader(),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 12.h),
                            _buildProfileSummaryCards(),
                            if (!_isStatsLoading && _creatorStats.isNotEmpty) ...[
                              SizedBox(height: 12.h),
                              _buildLevelProgressCard(),
                            ],
                            SizedBox(height: 10.h),
                            _buildSocialAccountsCard(),
                            SizedBox(height: 10.h),
                            _buildPersonalInfoCard(),
                            SizedBox(height: 10.h),
                            _buildRecentActivitiesCard(),
                            SizedBox(height: 10.h),
                            _buildPaymentMethodCard(),
                            SizedBox(height: 18.h),
                            _buildLogoutButton(),
                            SizedBox(height: 16.h),
                            Center(
                              child: Text(
                                'Clipkeo · Creator Profile',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 9.sp,
                                  letterSpacing: 0.3,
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
      ),
      ),
    );
  }


  Future<void> _fetchCreatorStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null || token.isEmpty) {
        if (mounted) setState(() => _isStatsLoading = false);
        return;
      }

      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/dashboard'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        if (mounted) setState(() => _isStatsLoading = false);
        return;
      }

      final decoded = jsonDecode(response.body);
      final rawData = decoded is Map ? decoded['data'] : null;
      if (rawData is! Map) {
        if (mounted) setState(() => _isStatsLoading = false);
        return;
      }

      if (!mounted) return;
      setState(() {
        _creatorStats = Map<String, dynamic>.from(rawData);
        _isStatsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isStatsLoading = false);
    }
  }

  Future<void> _fetchWalletSummary() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        if (mounted) setState(() => _isWalletStatsLoading = false);
        return;
      }

      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/wallet/dashboard'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        if (mounted) setState(() => _isWalletStatsLoading = false);
        return;
      }

      final decoded = jsonDecode(response.body);
      final rawData = decoded is Map ? decoded['data'] : null;

      if (!mounted) return;
      setState(() {
        _walletStats = rawData is Map
            ? Map<String, dynamic>.from(rawData)
            : {};
        _isWalletStatsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isWalletStatsLoading = false);
    }
  }

  Future<void> _fetchRecentActivities() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null || token.isEmpty) {
        if (mounted) setState(() => _isActivitiesLoading = false);
        return;
      }

      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/my-active-missions'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        if (mounted) setState(() => _isActivitiesLoading = false);
        return;
      }

      final decoded = jsonDecode(response.body);
      final rawData = decoded is Map ? decoded['data'] : null;
      final activities = rawData is List ? rawData.take(5).toList() : <dynamic>[];

      if (!mounted) return;
      setState(() {
        _recentActivities = activities;
        _isActivitiesLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isActivitiesLoading = false);
    }
  }

  Future<void> _refreshProfile() async {
    await Future.wait([
      fetchProfileData(),
      _fetchCreatorStats(),
      _fetchWalletSummary(),
      _fetchRecentActivities(),
    ]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _tiktokController.dispose();
    _instaController.dispose();
    _youtubeController.dispose();
    _bankNumController.dispose();
    _bankNameController.dispose();
    super.dispose();
  }

  int _asInt(dynamic value) {
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatProfileMoney(dynamic value) {
    final amount = num.tryParse(value?.toString() ?? '') ?? 0;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  Widget _buildProfileTopBar() {
    final unreadCount = _asInt(_creatorStats['unread_notifications_count']);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipkeoBrandLockup(
          markWidth: 29.w,
          markHeight: 18.h,
          wordmarkWidth: 54.w,
          wordmarkHeight: 18.h,
          gap: 3.w,
        ),
        const Spacer(),
        if (widget.onShowNotification != null)
          IconButton(
            tooltip: 'Notifikasi',
            padding: EdgeInsets.all(5.w),
            constraints: BoxConstraints.tightFor(width: 36.w, height: 36.h),
            visualDensity: VisualDensity.compact,
            onPressed: widget.onShowNotification,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                  size: 18.sp,
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: -5,
                    right: -7,
                    child: Container(
                      constraints: BoxConstraints(
                        minWidth: 14.w,
                        minHeight: 14.w,
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE84C4F),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        unreadCount > 99 ? '99+' : unreadCount.toString(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        // Gradasi menjadi latar langsung halaman profil, tanpa bentuk card.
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
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Pantulan putih lembut di belakang logo dan notifikasi.
          Positioned(
            top: -78.h,
            right: -42.w,
            child: Container(
              width: 210.w,
              height: 210.w,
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
          // Cahaya neon hijau lembut di bagian bawah header.
          Positioned(
            left: -82.w,
            bottom: -112.h,
            child: Container(
              width: 230.w,
              height: 230.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    neonGreen.withValues(alpha: 0.17),
                    neonGreen.withValues(alpha: 0.045),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            ),
          ),
          // Siluet logo Clipkeo, mengikuti watermark pada kartu Dompet.
          Positioned(
            right: -13.w,
            top: 53.h,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.075,
                child: SvgPicture.asset(
                  'assets/images/clipkeo_splash_mark.svg',
                  width: 142.w,
                  fit: BoxFit.contain,
                  semanticsLabel: 'Siluet logo Clipkeo',
                ),
              ),
            ),
          ),
          // Fade hitam di bagian bawah agar header menyatu dengan area card.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 96.h,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF0D0D0F).withValues(alpha: 0.0),
                      const Color(0xFF0D0D0F).withValues(alpha: 0.72),
                      const Color(0xFF0D0D0F),
                    ],
                    stops: const [0.0, 0.62, 1.0],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 15.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildProfileTopBar(),
                SizedBox(height: 13.h),
                _buildProfileHero(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHero() {
    final rawUsername = displayUsername.trim();
    final username = rawUsername.isEmpty
        ? '@username'
        : rawUsername.startsWith('@')
            ? rawUsername
            : '@$rawUsername';
    final hasStats = _creatorStats.isNotEmpty;

    final submissions = hasStats
        ? NumberFormat('#,##0', 'id_ID').format(
            _asInt(_creatorStats['total_submission']),
          )
        : '—';
    final level = hasStats
        ? (_creatorStats['current_level'] ?? 'Newbie Clipper').toString()
        : '—';
    final reputationPoints = hasStats
        ? NumberFormat('#,##0', 'id_ID').format(
            _asInt(_creatorStats['current_xp']),
          )
        : '—';

    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 4.h, 4.w, 8.h),
      child: Column(
        children: [
          Tooltip(
            message: 'Ubah foto profil',
            child: GestureDetector(
              onTap: _pickImage,
              child: CustomPaint(
                size: Size(82.w, 82.w),
                painter: _DashedCirclePainter(color: neonGreen),
                child: Padding(
                  padding: EdgeInsets.all(9.w),
                  child: CircleAvatar(
                    radius: 31.r,
                    backgroundColor: const Color(0xFF25282A),
                    backgroundImage: _imageFile != null
                        ? FileImage(_imageFile!)
                        : (avatarUrl != null && avatarUrl!.isNotEmpty)
                            ? NetworkImage(avatarUrl!)
                            : null,
                    child: (_imageFile == null &&
                            (avatarUrl == null || avatarUrl!.isEmpty))
                        ? Text(
                            displayName.isNotEmpty
                                ? displayName[0].toUpperCase()
                                : 'C',
                            style: TextStyle(
                              color: neonGreen,
                              fontSize: 23.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 9.h),
          Text(
            displayName.isEmpty ? 'Clipper' : displayName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: 19.sp,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            username,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white54,
              fontSize: 11.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 19.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildProfileMetric(
                value: submissions,
                label: 'Submission',
                icon: Icons.play_circle_outline_rounded,
              ),
              Container(
                width: 1,
                height: 42.h,
                color: Colors.white.withValues(alpha: 0.10),
              ),
              _buildProfileMetric(
                value: level,
                label: 'Level',
                icon: Icons.verified_rounded,
              ),
              Container(
                width: 1,
                height: 42.h,
                color: Colors.white.withValues(alpha: 0.10),
              ),
              _buildProfileMetric(
                value: reputationPoints,
                label: 'Reputation Point',
                icon: Icons.stars_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileMetric({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 5.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: neonGreen, size: 16.sp),
                SizedBox(width: 5.w),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4.h),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white60,
                fontSize: 9.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSummaryCards() {
    final balance = _walletStats.containsKey('balance')
        ? _formatProfileMoney(_walletStats['balance'])
        : (_isWalletStatsLoading ? 'Memuat...' : '—');
    final totalIncome = _walletStats.containsKey('total_income')
        ? _formatProfileMoney(_walletStats['total_income'])
        : (_isWalletStatsLoading ? 'Memuat...' : '—');
    final submissions = _creatorStats.containsKey('total_submission')
        ? NumberFormat('#,##0', 'id_ID').format(
            _asInt(_creatorStats['total_submission']),
          )
        : (_isStatsLoading ? 'Memuat...' : '—');
    final pendingBalance = _walletStats.containsKey('pending_balance')
        ? _formatProfileMoney(_walletStats['pending_balance'])
        : (_isWalletStatsLoading ? 'Memuat...' : '—');

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildProfileSummaryCard(
                label: 'Saldo Tersedia',
                value: balance,
                icon: Icons.account_balance_wallet_rounded,
              ),
            ),
            SizedBox(width: 9.w),
            Expanded(
              child: _buildProfileSummaryCard(
                label: 'Total Penghasilan',
                value: totalIncome,
                icon: Icons.trending_up_rounded,
              ),
            ),
          ],
        ),
        SizedBox(height: 9.h),
        Row(
          children: [
            Expanded(
              child: _buildProfileSummaryCard(
                label: 'Submission',
                value: submissions,
                icon: Icons.video_library_rounded,
              ),
            ),
            SizedBox(width: 9.w),
            Expanded(
              child: _buildProfileSummaryCard(
                label: 'Saldo Pending',
                value: pendingBalance,
                icon: Icons.hourglass_top_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileSummaryCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 82.h),
      padding: EdgeInsets.fromLTRB(11.w, 11.h, 10.w, 10.h),
      decoration: BoxDecoration(
        color: const Color(0xFF17191B),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.075),
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1B1F1C),
            Color(0xFF151719),
            Color(0xFF111315),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: neonGreen, size: 15.sp),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelProgressCard() {
    final currentXp = _asInt(_creatorStats['current_xp']);
    final targetXp = _asInt(_creatorStats['target_xp']);
    final progress = (_asInt(_creatorStats['level_progress_percent']) / 100)
        .clamp(0.0, 1.0);
    final nextLevel = (_creatorStats['next_level_name'] ?? 'Max Level')
        .toString();
    final currentLevel = (_creatorStats['current_level'] ?? 'Newbie Clipper')
        .toString();

    return Container(
      padding: EdgeInsets.all(13.w),
      decoration: BoxDecoration(
        color: const Color(0xFF171717),
        borderRadius: BorderRadius.circular(13.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.military_tech_outlined, color: neonGreen, size: 18.sp),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Level & Pencapaian',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                currentLevel,
                style: TextStyle(
                  color: neonGreen,
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$currentXp XP',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                targetXp > 0 ? '$targetXp XP' : 'Level maksimum',
                style: TextStyle(color: Colors.white54, fontSize: 9.5.sp),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(13.r),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6.h,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(neonGreen),
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            targetXp > 0
                ? 'Berikutnya: $nextLevel'
                : 'Kamu sudah mencapai level tertinggi.',
            style: TextStyle(color: Colors.white60, fontSize: 9.5.sp),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(13.w),
      decoration: BoxDecoration(
        color: const Color(0xFF171717),
        borderRadius: BorderRadius.circular(13.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: child,
    );
  }

  Widget _buildSocialAccountRow({
    required String platform,
    required String username,
    required String iconPath,
  }) {
    final hasUsername = username.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 7.h),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: Image.asset(
              iconPath,
              width: 30.w,
              height: 30.w,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 30.w,
                height: 30.w,
                color: const Color(0xFF303030),
                alignment: Alignment.center,
                child: Icon(Icons.link, color: neonGreen, size: 16.sp),
              ),
            ),
          ),
          SizedBox(width: 9.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  platform,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  hasUsername ? username : 'Belum ditambahkan',
                  style: TextStyle(
                    color: hasUsername ? Colors.white70 : Colors.white38,
                    fontSize: 9.5.sp,
                  ),
                ),
              ],
            ),
          ),
          Text(
            hasUsername ? 'Tersimpan' : '+ Tambah',
            style: TextStyle(
              color: hasUsername ? neonGreen : Colors.white60,
              fontSize: 9.5.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialAccountsCard() {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Akun Sosial Media',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () => _showEditSosmed(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                child: Text('Ubah', style: TextStyle(fontSize: 10.5.sp, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            'Username yang disimpan di Clipkeo untuk kebutuhan submission.',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 9.5.sp,
              height: 1.35,
            ),
          ),
          SizedBox(height: 6.h),
          _buildSocialAccountRow(
            platform: 'TikTok',
            username: _tiktokController.text,
            iconPath: 'assets/icons/tiktok.png',
          ),
          Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
          _buildSocialAccountRow(
            platform: 'Instagram',
            username: _instaController.text,
            iconPath: 'assets/icons/instagram.png',
          ),
          Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
          _buildSocialAccountRow(
            platform: 'YouTube',
            username: _youtubeController.text,
            iconPath: 'assets/icons/youtube.png',
          ),
          SizedBox(height: 4.h),
          Text(
            'Status tersimpan bukan tanda verifikasi OAuth dari platform sosial media.',
            style: TextStyle(
              color: Colors.white38,
              fontSize: 9.sp,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoCard() {
    final isComplete = displayName.isNotEmpty &&
        displayEmail.isNotEmpty &&
        _phoneController.text.isNotEmpty;

    return _buildSectionCard(
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFC8FF00),
            surface: Color(0xFF171717),
          ),
        ),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          iconColor: neonGreen,
          collapsedIconColor: Colors.white60,
          title: Text(
            'Informasi Personal',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.5.sp,
              fontWeight: FontWeight.w900,
            ),
          ),
          subtitle: Padding(
            padding: EdgeInsets.only(top: 3.h),
            child: Text(
              isComplete ? 'Informasi utama sudah lengkap' : 'Lengkapi data akun kamu',
              style: TextStyle(color: Colors.white60, fontSize: 9.5.sp),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: (isComplete ? neonGreen : Colors.orange)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Text(
                  isComplete ? 'Lengkap' : 'Perlu dilengkapi',
                  style: TextStyle(
                    color: isComplete ? neonGreen : Colors.orangeAccent,
                    fontSize: 8.5.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: 5.w),
              Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white60, size: 18.sp),
            ],
          ),
          children: [
            Divider(color: Colors.white.withValues(alpha: 0.08), height: 14.h),
            _buildInfoLine('Nama lengkap', displayName),
            _buildInfoLine('Email', displayEmail),
            _buildInfoLine(
              'Nomor WhatsApp',
              _phoneController.text.isEmpty ? 'Belum diisi' : _phoneController.text,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _showEditBasicInfo(context),
                icon: Icon(Icons.edit_outlined, size: 14.sp),
                label: const Text('Ubah informasi'),
                style: TextButton.styleFrom(
                  foregroundColor: neonGreen,
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  textStyle: TextStyle(fontSize: 10.5.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoLine(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104.w,
            child: Text(
              label,
              style: TextStyle(color: Colors.white54, fontSize: 9.5.sp),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivitiesCard() {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aktivitas Terakhir',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 8.h),
          if (_isActivitiesLoading)
            Center(
              child: Padding(
                padding: EdgeInsets.all(10.h),
                child: CircularProgressIndicator(
                  color: neonGreen,
                  strokeWidth: 2,
                ),
              ),
            )
          else if (_recentActivities.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 10.h),
              child: Text(
                'Belum ada aktivitas submission.',
                style: TextStyle(color: Colors.white54, fontSize: 10.5.sp),
              ),
            )
          else
            ..._recentActivities.map((activity) {
              final item = activity is Map
                  ? Map<String, dynamic>.from(activity)
                  : <String, dynamic>{};
              final campaign = item['campaign'] is Map
                  ? Map<String, dynamic>.from(item['campaign'])
                  : <String, dynamic>{};
              final status = (item['status'] ?? 'pending').toString().toLowerCase();
              final statusLabel = status == 'approved'
                  ? 'Disetujui'
                  : status == 'rejected'
                      ? 'Ditolak'
                      : status == 'paid'
                          ? 'Dibayar'
                          : 'Diproses';
              final statusColor = status == 'approved' || status == 'paid'
                  ? neonGreen
                  : status == 'rejected'
                      ? Colors.redAccent
                      : Colors.orangeAccent;

              return Padding(
                padding: EdgeInsets.symmetric(vertical: 6.h),
                child: Row(
                  children: [
                    Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFF292929),
                        borderRadius: BorderRadius.circular(9.r),
                      ),
                      child: Icon(
                        Icons.movie_creation_outlined,
                        color: neonGreen,
                        size: 16.sp,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (campaign['title'] ?? 'Campaign submission').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            (item['created_at'] ?? '').toString(),
                            style: TextStyle(color: Colors.white54, fontSize: 9.sp),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 7.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 8.5.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodCard() {
    final account = _bankNumController.text;
    final bank = account.isEmpty ? 'Belum ditambahkan' : _selectedBank;
    final maskedAccount = account.isEmpty
        ? 'Nomor rekening belum diisi'
        : account.length <= 4
            ? account
            : '\u2022\u2022\u2022\u2022 ${account.substring(account.length - 4)}';

    return _buildModularMenu(
      title: 'Metode Pembayaran',
      subtitle: '$bank · $maskedAccount',
      icon: SolarIconsOutline.card,
      color: neonGreen,
      onTap: () => _showEditBank(context),
    );
  }

  Widget _buildLogoutButton() {
    return OutlinedButton.icon(
      onPressed: () => _doLogout(context),
      icon: Icon(Icons.logout_rounded, size: 16.sp),
      label: const Text('Keluar dari Akun'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.redAccent,
        side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.45)),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        textStyle: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700),
        minimumSize: Size(double.infinity, 44.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    );
  }

  Widget _buildMiniSocialIcon(String assetPath) {
    return Padding(
      padding: EdgeInsets.only(right: 12.w),
      child: ClipRRect(
        // 1. Tentukan radius di sini (misal 8 agar tidak terlalu bulat)
        borderRadius: BorderRadius.circular(8.r),
        child: Image.asset(
          assetPath,
          width: 26.w,
          height: 26.w,
          fit: BoxFit.cover, // Pastikan dicover agar pemotongan radius rapi
          errorBuilder: (context, error, stackTrace) =>
              Icon(Icons.broken_image, size: 18.sp, color: Colors.white24),
        ),
      ),
    );
  }

  // 3. MODULAR MENU ITEM
  // --- MODULAR MENU WIDGET (VERSI BLACK & NEON) ---
  Widget _buildModularMenu({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color
    color, // Parameter ini kita abaikan untuk mode normal, kita paksa jadi hijau
    required VoidCallback onTap,
    bool isDanger = false, // Untuk tombol Logout
  }) {
    // TENTUKAN WARNA
    // Jika tombol Logout (Danger), tetap Merah. Jika Menu biasa, jadi Hitam-Hijau.
    Color boxColor = isDanger
        ? const Color(0xFFFEF2F2)
        : const Color(0xFF252525); // Hitam Elegan
    Color iconColor = isDanger ? Colors.white : neonGreen; // Ikon Hijau Neon
    Color titleColor = isDanger ? Colors.red : Colors.white; // Teks Putih
    Color subtitleColor = isDanger
        ? Colors.red.withOpacity(0.6)
        : Colors.grey[500]!;
    Color borderColor = isDanger
        ? Colors.red.withOpacity(0.2)
        : Colors.white.withOpacity(0.1);

    return Material(
      color: const Color(0x00000000),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: borderColor,
              width: 1,
            ), // Border tipis biar rapi
            boxShadow: isDanger
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 5,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          child: Row(
            children: [
              // --- ICON BOX (KIRI) ---
              Container(
                padding: EdgeInsets.all(9.w),
                decoration: BoxDecoration(
                  color: isDanger
                      ? Colors.red
                      : const Color(0xFF252525), // Background Ikon
                  shape: BoxShape.circle,
                  // Kasih border hijau tipis di sekeliling ikon biar menyala
                  border: Border.all(
                    color: isDanger
                        ? Colors.transparent
                        : neonGreen.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Icon(icon, color: iconColor, size: 18.sp),
              ),

              SizedBox(width: 10.w),

              // --- TEXT (TENGAH) ---
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: titleColor, // Putih
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: subtitleColor, // Abu-abu
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // --- ARROW (KANAN) ---
              // Panah kecil biar user tau ini bisa diklik
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13.sp,
                color: isDanger
                    ? Colors.red.withOpacity(0.4)
                    : const Color.fromARGB(255, 255, 255, 255),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- POP UP FORMS ---

  // --- MODAL DATA PRIBADI (STYLE BARU) ---
  void _showEditBasicInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: FadeInUp(
            duration: const Duration(milliseconds: 500),
            delay: const Duration(milliseconds: 200),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30.r)),
              ),
              child: FadeInUp(
                duration: const Duration(milliseconds: 400),
                delay: const Duration(milliseconds: 200),
                child: Column(
                  children: [
                    // HEADER
                    SizedBox(height: 16.h),
                    Center(
                      child: Container(
                        width: 40.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      "Data Pribadi",
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Divider(color: Colors.grey[200]),

                    // CONTENT
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 10.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Nama Lengkap",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            _buildTextField(
                              "Nama Kamu",
                              _nameController,
                              prefix: Icon(
                                SolarIconsBold.user,
                                size: 20.sp,
                                color: const Color(0xFF1F1F1F),
                              ),
                            ),

                            SizedBox(height: 20.h),

                            // EMAIL (READ ONLY)
                            Text(
                              "Email Address",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Opacity(
                              opacity: 0.8,
                              child: _buildTextField(
                                "email@kamu.com",
                                _emailController,
                                prefix: Icon(
                                  SolarIconsBold.letter,
                                  size: 20.sp,
                                  color: const Color(0xFF1F1F1F),
                                ),
                                isEnabled: false,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              "Hubungi admin jika ingin mengubah email.",
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: Colors.grey,
                              ),
                            ),

                            SizedBox(height: 20.h),

                            Text(
                              "Nomor WhatsApp",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            _buildTextField(
                              "08xxxxxxxx",
                              _phoneController,
                              prefix: Icon(
                                SolarIconsBold.phone,
                                size: 20.sp,
                                color: const Color(0xFF1F1F1F),
                              ),
                              isNumber: true,
                            ),

                            SizedBox(height: 50.h),
                          ],
                        ),
                      ),
                    ),

                    // FOOTER BUTTON
                    Container(
                      padding: EdgeInsets.all(20.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Colors.grey[100]!),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _updateProfile();
                            // Update UI lokal biar langsung berubah
                            setState(() {
                              displayName = _nameController.text;
                              displayEmail = _emailController.text;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: neonGreen,
                            padding: EdgeInsets.symmetric(vertical: 15.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          child: Text(
                            "Simpan Perubahan",
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w800,
                              fontSize: 17.sp,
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
        );
      },
    );
  }

  // --- MODAL AKUN SOSMED (STYLE BARU) ---
  void _showEditSosmed(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: FadeInUp(
            duration: const Duration(milliseconds: 400),
            delay: const Duration(milliseconds: 200),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30.r)),
              ),
              child: FadeInUp(
                duration: const Duration(milliseconds: 400),
                delay: const Duration(milliseconds: 200),
                child: Column(
                  children: [
                    // HEADER
                    SizedBox(height: 16.h),
                    Center(
                      child: Container(
                        width: 40.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      "Hubungkan Akun",
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Divider(color: Colors.grey[200]),

                    // CONTENT
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 10.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Username TikTok",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            _buildTextField(
                              "@username",
                              _tiktokController,
                              prefix: _buildMiniSocialIcon(
                                'assets/icons/tiktok.png',
                              ),
                            ),

                            SizedBox(height: 20.h),

                            Text(
                              "Username Instagram",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            _buildTextField(
                              "@username",
                              _instaController,
                              prefix: _buildMiniSocialIcon(
                                'assets/icons/instagram.png',
                              ),
                            ),

                            SizedBox(height: 20.h),

                            Text(
                              "Link / ID YouTube",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            _buildTextField(
                              "Channel ID",
                              _youtubeController,
                              prefix: _buildMiniSocialIcon(
                                'assets/icons/youtube.png',
                              ),
                            ),

                            SizedBox(height: 50.h),
                          ],
                        ),
                      ),
                    ),

                    // FOOTER BUTTON
                    Container(
                      padding: EdgeInsets.all(20.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Colors.grey[100]!),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _updateProfile();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: neonGreen,
                            padding: EdgeInsets.symmetric(vertical: 15.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          child: Text(
                            "Simpan Sosmed",
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w800,
                              fontSize: 17.sp,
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
        );
      },
    );
  }

  // --- MODAL EDIT BANK (VERSI HYBRID: BCA GAMBAR, SISANYA ICON) ---
  void _showEditBank(BuildContext context) {
    // ... (Bagian Logic Safe Guard tetap sama) ...
    String safeValue = _selectedBank;
    if (!_bankList.contains(safeValue)) safeValue = _bankList.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: FadeInUp(
            duration: const Duration(milliseconds: 400),
            delay: const Duration(milliseconds: 200),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30.r)),
              ),
              child: FadeInUp(
                duration: const Duration(milliseconds: 400),
                delay: const Duration(milliseconds: 200),
                child: Column(
                  children: [
                    SizedBox(height: 16.h),
                    Center(
                      child: Container(
                        width: 40.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      "Metode Pembayaran",
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Divider(color: Colors.grey[200]),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20.w,
                          vertical: 10.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Nama Bank / E-Wallet",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),

                            // --- 🔥 GANTI DROPDOWN DENGAN INI (SELECTOR) 🔥 ---
                            // Ini bentuknya kayak tombol, tapi desainnya mirip input form
                            // --- 1. Bungkus InkWell dengan FadeInUp ---
                            FadeInUp(
                              duration: const Duration(milliseconds: 500),
                              delay: const Duration(
                                milliseconds: 200,
                              ), // Muncul setelah input di atasnya
                              child: InkWell(
                                onTap: () {
                                  // Saat diklik, buka list bank baru
                                  _showBankListModal(context);
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 15.w,
                                    vertical: 14.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FAFB),
                                    borderRadius: BorderRadius.circular(12.r),
                                    border: Border.all(
                                      color: Colors.transparent,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      // --- 2. LOGO BANK (Bisa dikasih animasi Pulse biar makin elite) ---
                                      FadeIn(
                                        duration: const Duration(
                                          milliseconds: 500,
                                        ),
                                        child: Container(
                                          width: 45.w,
                                          height: 30.h,
                                          margin: EdgeInsets.only(right: 12.w),
                                          child:
                                              _getBankLogoPath(
                                                safeValue,
                                              ).isNotEmpty
                                              ? Image.asset(
                                                  _getBankLogoPath(safeValue),
                                                  fit: BoxFit.contain,
                                                )
                                              : Icon(
                                                  Icons.account_balance_wallet,
                                                  color: Colors.blueGrey,
                                                  size: 20.sp,
                                                ),
                                        ),
                                      ),

                                      // NAMA BANK
                                      Expanded(
                                        child: Text(
                                          safeValue,
                                          style: TextStyle(
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),

                                      // ICON PANAH KE BAWAH
                                      Icon(
                                        Icons.keyboard_arrow_down,
                                        color: Colors.grey,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // --------------------------------------------------
                            SizedBox(height: 20.h),

                            // FIELD LAINNYA (TETAP SAMA)
                            Text(
                              "Nomor Rekening",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            _buildTextField(
                              "Contoh: 1234567890",
                              _bankNumController,
                              prefix: Icon(
                                SolarIconsBold.pen,
                                size: 20.sp,
                                color: const Color(0xFF1F1F1F),
                              ),
                              isNumber: true,
                            ),

                            SizedBox(height: 20.h),

                            Text(
                              "Atas Nama Pemilik",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            _buildTextField(
                              "Contoh: Nama Kamu",
                              _bankNameController,
                              prefix: Icon(
                                SolarIconsBold.textField,
                                size: 20.sp,
                                color: const Color(0xFF1F1F1F),
                              ),
                            ),

                            SizedBox(height: 50.h),
                          ],
                        ),
                      ),
                    ),

                    // TOMBOL SIMPAN
                    Container(
                      padding: EdgeInsets.all(20.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Colors.grey[100]!),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _updateProfile();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: neonGreen,
                            padding: EdgeInsets.symmetric(vertical: 15.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          child: Text(
                            "Simpan Data Bank",
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w800,
                              fontSize: 17.sp,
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
        );
      },
    );
  }

  // --- FUNGSI PILIH BANK (MODEL LIST BIASA - ANTI CRASH) ---
  void _showBankListModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) {
        return Container(
          padding: EdgeInsets.symmetric(vertical: 18.h),
          height: 500.h, // Tinggi list
          child: Column(
            children: [
              Text(
                "Pilih Bank / E-Wallet",
                style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10.h),
              Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: _bankList.length,
                  itemBuilder: (context, index) {
                    String bank = _bankList[index];
                    String logoPath = _getBankLogoPath(bank);
                    bool isSelected = _selectedBank == bank;

                    return ListTile(
                      onTap: () {
                        setState(() {
                          _selectedBank = bank; // Update pilihan
                        });
                        Navigator.pop(context); // Tutup list

                        // Trik: Refresh modal utama agar tampilan berubah
                        Navigator.pop(context); // Tutup modal edit lama
                        _showEditBank(context); // Buka lagi (Refresh UI)
                      },
                      leading: Container(
                        width: 50.w,
                        height: 35.h,
                        padding: EdgeInsets.all(4.r),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        // DISINI GAMBAR AKAN TAMPIL DENGAN AMAN
                        child: logoPath.isNotEmpty
                            ? Image.asset(logoPath, fit: BoxFit.contain)
                            : Icon(
                                Icons.account_balance_wallet,
                                color: Colors.blueGrey,
                                size: 20.sp,
                              ),
                      ),
                      title: Text(
                        bank,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15.sp,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle, color: neonGreen)
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- HELPER TEXT FIELD (UPDATED) ---
  Widget _buildTextField(
    String hint,
    TextEditingController controller, {
    Widget? prefix,
    bool isNumber = false,
    bool isEnabled = true, // Tambah isEnabled
  }) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      enabled: isEnabled, // <-- Logic Read Only
      style: TextStyle(
        color: isEnabled
            ? Colors.black
            : Colors.grey[600], // Text abu jika disabled
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15.sp),
        prefixIcon: prefix != null
            ? Padding(padding: EdgeInsets.all(12.w), child: prefix)
            : null,
        filled: true,
        // Warna background beda dikit kalau disabled biar user paham
        fillColor: isEnabled ? const Color(0xFFF9FAFB) : Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 14.h),
      ),
    );
  }
}
