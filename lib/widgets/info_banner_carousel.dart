import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api/api_endpoints.dart';
import '../core/api/dio_client.dart';
import '../core/theme/app_theme.dart';

class _InfoItem {
  final String title;
  final String subtitle;
  final String tag;
  final String dateLabel;
  final String? imageUrl;
  final List<Color> gradientColors;
  final IconData icon;
  final String fullContent;

  const _InfoItem({
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.dateLabel,
    this.imageUrl,
    required this.gradientColors,
    required this.icon,
    required this.fullContent,
  });
}

class InfoBannerCarousel extends StatefulWidget {
  const InfoBannerCarousel({super.key});

  @override
  State<InfoBannerCarousel> createState() => _InfoBannerCarouselState();
}

class _InfoBannerCarouselState extends State<InfoBannerCarousel> {
  static const List<List<Color>> _palette = [
    [AppTheme.emerald800, AppTheme.emerald600],
    [Color(0xFF0F766E), Color(0xFF14B8A6)],
    [Color(0xFF3730A3), Color(0xFF6366F1)],
    [Color(0xFFB45309), Color(0xFFF59E0B)],
  ];

  static const List<_InfoItem> _defaultItems = [
    _InfoItem(
      title: 'Informasi Keuangan & Tabungan Santri',
      subtitle:
          'Pantau saldo bank santri, riwayat transaksi, dan tagihan SPP kapan saja secara real-time.',
      tag: 'Keuangan',
      dateLabel: 'Layanan 24 Jam',
      gradientColors: [AppTheme.emerald800, AppTheme.emerald600],
      icon: Icons.account_balance_wallet_rounded,
      fullContent:
          'Wali santri dapat memantau saldo rekening santri, mutasi keluar-masuk, rincian tagihan, serta melakukan pengisian dana (top-up) langsung melalui aplikasi Tamjid Wali.',
    ),
    _InfoItem(
      title: 'Perizinan Kepulangan & Keluar Pesantren',
      subtitle:
          'Ajukan izin santri dan pantau status persetujuan pengurus langsung dari ponsel Anda.',
      tag: 'Perizinan',
      dateLabel: 'Terintegrasi Kamtib',
      gradientColors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
      icon: Icons.assignment_turned_in_rounded,
      fullContent:
          'Seluruh proses pengajuan izin kepulangan maupun izin keluar pesantren tercatat secara digital dan langsung diteruskan ke bagian keamanan serta tarbiyah.',
    ),
    _InfoItem(
      title: 'Pantau Presensi & Kedisiplinan Santri',
      subtitle:
          'Cek kehadiran kegiatan belajar madrasah serta catatan kedisiplinan santri secara berkala.',
      tag: 'Akademik',
      dateLabel: 'Update Berkala',
      gradientColors: [Color(0xFF3730A3), Color(0xFF6366F1)],
      icon: Icons.fact_check_rounded,
      fullContent:
          'Laporan presensi harian dan catatan pembinaan ketertiban tersedia agar wali santri dapat memantau perkembangan disiplin dan keaktifan belajar putra-putrinya di pondok.',
    ),
    _InfoItem(
      title: 'Pendaftaran Santri Baru (PSB) Online',
      subtitle:
          'Daftarkan calon santri baru dan lacak status verifikasi berkas secara mudah dan transparan.',
      tag: 'PSB Pondok',
      dateLabel: 'Informasi Resmi',
      gradientColors: [Color(0xFFB45309), Color(0xFFF59E0B)],
      icon: Icons.how_to_reg_rounded,
      fullContent:
          'Pendaftaran santri baru Pondok Pesantren Miftahul Ulum Panyeppen dapat diajukan langsung dari aplikasi melalui menu Pendaftaran PSB beserta pemantauan status pendaftarannya.',
    ),
  ];

  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;
  List<_InfoItem> _items = _defaultItems;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.88);
    _startAutoSlide();
    _fetchNews();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients || _items.length <= 1) return;
      final nextPage = (_currentPage + 1) % _items.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  String _stripHtml(String raw) {
    return raw
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String? _resolveImageUrl(String? image) {
    if (image == null || image.trim().isEmpty) return null;
    final trimmed = image.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    if (clean.startsWith('storage/')) {
      return '${ApiEndpoints.smpBase}/$clean';
    }
    return '${ApiEndpoints.smpBase}/storage/$clean';
  }

  String _formatDateLabel(dynamic rawDate) {
    if (rawDate == null) return 'Informasi Pondok';
    final parsed = DateTime.tryParse(rawDate.toString());
    if (parsed == null) return 'Informasi Pondok';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  Future<void> _fetchNews() async {
    try {
      final response = await DioClient().dio.get(ApiEndpoints.smpNews);
      final body = response.data;
      if (body is! Map<String, dynamic>) return;

      final rawList = body['data'];
      if (rawList is! List || rawList.isEmpty) return;

      final parsed = <_InfoItem>[];
      for (var i = 0; i < rawList.length; i++) {
        final item = rawList[i];
        if (item is! Map) continue;

        final published = item['is_published'];
        if (published != null &&
            published != true &&
            published.toString().toLowerCase() != 'publish') {
          continue;
        }

        final title = item['title']?.toString().trim() ?? '';
        final content = _stripHtml(item['content']?.toString() ?? '');
        if (title.isEmpty) continue;

        parsed.add(
          _InfoItem(
            title: title,
            subtitle: content.isNotEmpty
                ? content
                : 'Klik untuk membaca informasi selengkapnya.',
            tag: 'Info Pesantren',
            dateLabel: _formatDateLabel(item['created_at']),
            imageUrl: _resolveImageUrl(item['image']?.toString()),
            gradientColors: _palette[parsed.length % _palette.length],
            icon: Icons.campaign_rounded,
            fullContent: content.isNotEmpty ? content : title,
          ),
        );
      }

      if (mounted && parsed.isNotEmpty) {
        setState(() {
          _items = parsed;
          _currentPage = 0;
        });
        if (_pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
        _startAutoSlide();
      }
    } catch (_) {
      // Gunakan informasi default saat offline atau endpoint belum tersedia
    }
  }

  void _showInfoDetail(BuildContext context, _InfoItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.slate200,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: item.gradientColors.first.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        item.tag,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: item.gradientColors.first,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.dateLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.slate500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.slate900,
                  ),
                ),
                if (item.imageUrl != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      item.imageUrl!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: SingleChildScrollView(
                    child: Text(
                      item.fullContent,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: AppTheme.slate600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.emerald700,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Informasi Pesantren',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.slate900,
                ),
              ),
              Text(
                '${_currentPage + 1}/${_items.length}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.slate500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 142,
          child: PageView.builder(
            controller: _pageController,
            padEnds: false,
            itemCount: _items.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              _startAutoSlide();
            },
            itemBuilder: (context, index) {
              final item = _items[index];
              final leftPad = index == 0 ? 20.0 : 10.0;
              final rightPad = index == _items.length - 1 ? 20.0 : 0.0;

              return Padding(
                padding: EdgeInsets.only(left: leftPad, right: rightPad),
                child: _InfoCard(
                  item: item,
                  onTap: () => _showInfoDetail(context, item),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_items.length, (index) {
            final isActive = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive ? AppTheme.emerald600 : AppTheme.slate200,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final _InfoItem item;
  final VoidCallback onTap;

  const _InfoCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: item.gradientColors,
            ),
            boxShadow: [
              BoxShadow(
                color: item.gradientColors.first.withValues(alpha: 0.24),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.tag,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.dateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 11.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          'Baca selengkapnya',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.95),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (item.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    item.imageUrl!,
                    width: 78,
                    height: 92,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _FallbackIconBadge(
                      icon: item.icon,
                    ),
                  ),
                )
              else
                _FallbackIconBadge(icon: item.icon),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackIconBadge extends StatelessWidget {
  final IconData icon;

  const _FallbackIconBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
        ),
      ),
      child: Icon(icon, color: Colors.white, size: 30),
    );
  }
}
