import 'package:flutter/material.dart';

import 'search_campaign_screen.dart';

/// Beranda Android Clipkeo.
/// Halaman ini menggunakan data dan komponen campaign yang sama dengan
/// halaman pencarian, tetapi menampilkan layout marketplace.
class DashboardScreen extends StatelessWidget {
  final VoidCallback onShowSearch;
  final VoidCallback onShowNotification;

  const DashboardScreen({
    super.key,
    required VoidCallback onShowLeaderboard,
    required VoidCallback onShowWithdraw,
    required this.onShowSearch,
    required VoidCallback onShowMission,
    required this.onShowNotification,
  });

  @override
  Widget build(BuildContext context) {
    return SearchCampaignScreen(
      onBack: onShowSearch,
      isHome: true,
      onShowNotification: onShowNotification,
    );
  }
}
