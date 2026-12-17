import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_endpoints.dart';
import '../../core/notifications/fcm_service.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/finance_provider.dart';
import '../../providers/student_provider.dart';
import '../../widgets/compact_student_carousel.dart';
import '../../widgets/info_banner_carousel.dart';
import '../../widgets/student_info_panels.dart';
import '../amalan/daily_practices_screen.dart';
import '../finance/summary_screen.dart';
import '../history/pondok_history_screen.dart';
import '../ibadah/hijri_calendar_screen.dart';
import '../ibadah/prayer_times_screen.dart';
import '../ibadah/qibla_compass_screen.dart';
import '../kamtib/leave_screen.dart';
import '../kamtib/violation_screen.dart';
import '../majmu/majmu_screen.dart';
import '../notifications/notification_screen.dart';
import '../profile/profile_screen.dart';
import '../student/student_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final AuthProvider authProvider;
  final VoidCallback onLogout;

  const HomeScreen({
    super.key,
    required this.authProvider,
    required this.onLogout,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final ValueNotifier<StudentQuickTab> _studentTabNotifier =
      ValueNotifier<StudentQuickTab>(StudentQuickTab.kepesantrenan);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStudents();
    });
  }

  @override
  void dispose() {
    _studentTabNotifier.dispose();
    super.dispose();
  }

  void _loadStudents() {
    final auth = widget.authProvider;
    final studentProvider = context.read<StudentProvider>();
    final nik = auth.currentUser?.profile?.nik ?? '';
    if (nik.isNotEmpty) {
      studentProvider.fetchStudentsByNik(nik).then((_) {
        _syncFinance();
      });
    }
  }

  void _syncFinance() {
    final sp = context.read<StudentProvider>();
    final active = sp.activeStudent;
    if (active != null) {
      context.read<FinanceProvider>().refreshAll(
        active.nis,
        studentId: active.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.slate50,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildHomeTab(context),
            StudentDetailScreen(tabNotifier: _studentTabNotifier),
            const FinanceSummaryScreen(),
            ProfileScreen(onLogout: widget.onLogout),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: NavigationBar(
            height: 64,
            elevation: 0,
            backgroundColor: Colors.transparent,
            selectedIndex: _currentIndex,
            indicatorColor: AppTheme.emerald100,
            onDestinationSelected: (idx) {
              setState(() => _currentIndex = idx);
              if (idx == 2) {
                _syncFinance();
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined, color: AppTheme.slate600),
                selectedIcon: Icon(
                  Icons.home_rounded,
                  color: AppTheme.emerald700,
                ),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.people_outline_rounded,
                  color: AppTheme.slate600,
                ),
                selectedIcon: Icon(
                  Icons.people_rounded,
                  color: AppTheme.emerald700,
                ),
                label: 'Anak',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppTheme.slate600,
                ),
                selectedIcon: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: AppTheme.emerald700,
                ),
                label: 'Keuangan',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.person_outline_rounded,
                  color: AppTheme.slate600,
                ),
                selectedIcon: Icon(
                  Icons.person_rounded,
                  color: AppTheme.emerald700,
                ),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    final user = widget.authProvider.currentUser;
    final profile = user?.profile;

    // Gunakan fullName wali secara utuh, bukan hanya firstName
    final fullName = (profile != null && profile.fullName.isNotEmpty)
        ? profile.fullName
        : (user != null && user.name.isNotEmpty ? user.name : 'Wali Santri');

    return RefreshIndicator(
      onRefresh: () async {
        await widget.authProvider.fetchProfile();
        _loadStudents();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Unified Seamless Header (Status Bar + Greeting + Foto Orang Tua)
            _buildSeamlessHeader(fullName, profile?.nik, profile?.photo),
            const SizedBox(height: 14),

            // 1. Card Info Anak Landscape Ramping (Auto-Slide)
            Consumer<StudentProvider>(
              builder: (context, sp, _) {
                if (sp.status == StudentStatus.loading) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      height: 82,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppTheme.slate200,
                          width: 0.8,
                        ),
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: AppTheme.emerald600,
                            strokeWidth: 2.2,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                if (sp.students.isEmpty) {
                  return const SizedBox.shrink();
                }

                return CompactStudentCarousel(
                  students: sp.students,
                  activeStudent: sp.activeStudent,
                  autoSlideEnabled: _currentIndex == 0,
                  onSelect: (student) {
                    sp.switchActiveStudent(student);
                    _syncFinance();
                  },
                  onOpenDetail: () => setState(() => _currentIndex = 1),
                );
              },
            ),

            const SizedBox(height: 16),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Layanan & Menu Utama',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.slate900,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Grid Menu 4 Kolom Ramping
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.count(
                padding: EdgeInsets.zero,
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 8,
                childAspectRatio: 0.95,
                children: [
                  _MenuCard(
                    icon: Icons.people_alt_rounded,
                    color: AppTheme.emerald600,
                    label: 'Anak Saya',
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                  _MenuCard(
                    icon: Icons.account_balance_wallet_rounded,
                    color: AppTheme.indigo500,
                    label: 'Keuangan',
                    onTap: () {
                      setState(() => _currentIndex = 2);
                      _syncFinance();
                    },
                  ),
                  _MenuCard(
                    icon: Icons.fact_check_rounded,
                    color: AppTheme.teal600,
                    label: 'Presensi',
                    onTap: () {
                      _studentTabNotifier.value = StudentQuickTab.presensi;
                      setState(() => _currentIndex = 1);
                    },
                  ),
                  _MenuCard(
                    icon: Icons.assignment_rounded,
                    color: AppTheme.amber500,
                    label: 'Perizinan',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LeaveScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuCard(
                    icon: Icons.shield_rounded,
                    color: AppTheme.rose500,
                    label: 'Kedisiplinan',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ViolationScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuCard(
                    icon: Icons.menu_book_rounded,
                    color: AppTheme.emerald700,
                    label: 'Amalan Harian',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DailyPracticesScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuCard(
                    icon: Icons.auto_stories_rounded,
                    color: AppTheme.emerald800,
                    label: "Majmu'",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MajmuScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuCard(
                    icon: Icons.account_balance_rounded,
                    color: AppTheme.teal600,
                    label: 'Sejarah',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PondokHistoryScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuCard(
                    icon: Icons.calendar_month_rounded,
                    color: AppTheme.emerald600,
                    label: 'Kalender Hijriah',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HijriCalendarScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuCard(
                    icon: Icons.access_time_filled_rounded,
                    color: AppTheme.teal600,
                    label: 'Jadwal Sholat',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrayerTimesScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuCard(
                    icon: Icons.explore_rounded,
                    color: AppTheme.amber500,
                    label: 'Kompas Kiblat',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const QiblaCompassScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Section Informasi Auto-Slide
            const InfoBannerCarousel(),
          ],
        ),
      ),
    );
  }

  String? _resolveParentPhotoUrl(String? photo) {
    if (photo == null || photo.trim().isEmpty) return null;
    final trimmed = photo.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    if (clean.startsWith('storage/')) {
      return '${ApiEndpoints.smpBase}/$clean';
    }
    return '${ApiEndpoints.smpBase}/storage/$clean';
  }

  /// App Header menyatu utuh dari Status Bar sampai kartu sapaan + foto orang tua
  Widget _buildSeamlessHeader(String fullName, String? nik, String? photo) {
    final topPadding = MediaQuery.of(context).padding.top;
    final photoUrl = _resolveParentPhotoUrl(photo);
    final initial = fullName.isNotEmpty ? fullName[0].toUpperCase() : 'W';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: topPadding + 12,
        left: 20,
        right: 20,
        bottom: 24,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.emerald800, AppTheme.emerald600],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emerald700.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris Atas: Brand Title & Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/logo.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'E-PANYEPPEN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  _NotificationBell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Colors.white70,
                    ),
                    tooltip: 'Keluar',
                    onPressed: widget.onLogout,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Sapaan, Nama Lengkap & Foto Orang Tua di Samping Kanan
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Assalamu\u2019alaikum,',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      fullName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_user_rounded,
                            color: AppTheme.emerald400,
                            size: 15,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              nik != null && nik.isNotEmpty
                                  ? 'NIK: $nik'
                                  : 'Wali Santri Terdaftar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () => setState(() => _currentIndex = 3),
                child: Container(
                  width: 62,
                  height: 62,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.25),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.75),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: photoUrl != null
                        ? Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: AppTheme.emerald700,
                              alignment: Alignment.center,
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          )
                        : Container(
                            color: AppTheme.emerald700,
                            alignment: Alignment.center,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.slate800,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  final VoidCallback onTap;

  const _NotificationBell({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final unread = PushNotificationService().unreadCount;

    return Stack(
      alignment: Alignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined, color: Colors.white),
          tooltip: 'Notifikasi',
          onPressed: onTap,
        ),
        if (unread > 0)
          Positioned(
            right: 8,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.rose500,
                borderRadius: BorderRadius.circular(5),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                unread > 99 ? '99+' : '$unread',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
