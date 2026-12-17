import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import 'amalan_collection_screen.dart';
import 'parent_prayers_screen.dart';
import 'sirrun_najah_screen.dart';

class _DailyPracticeMenuItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String tag;

  const _DailyPracticeMenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.tag,
  });
}

/// Halaman Daftar Menu Amalan Harian
class DailyPracticesScreen extends StatelessWidget {
  const DailyPracticesScreen({super.key});

  static const List<_DailyPracticeMenuItem> _menuItems = [
    _DailyPracticeMenuItem(
      title: 'Sirrun Najah Wa Salamah',
      subtitle: 'Kumpulan wirid, doa, dan amalan khas Pondok Pesantren Panyeppen',
      icon: Icons.auto_stories_rounded,
      color: AppTheme.emerald800,
      tag: 'Khusus Pondok',
    ),
    _DailyPracticeMenuItem(
      title: 'Doa Orang Tua untuk Anak',
      subtitle: 'Kumpulan doa memohon keberkahan ilmu & akhlak santri',
      icon: Icons.favorite_rounded,
      color: AppTheme.rose500,
      tag: 'Doa Pilihan',
    ),
    _DailyPracticeMenuItem(
      title: 'Doa Sehari-hari',
      subtitle: 'Doa bangun tidur, makan, belajar, hingga menjelang tidur',
      icon: Icons.wb_sunny_rounded,
      color: AppTheme.amber500,
      tag: 'Harian',
    ),
    _DailyPracticeMenuItem(
      title: 'Dzikir Pagi & Petang',
      subtitle: 'Bacaan dzikir harian pada waktu pagi dan sore',
      icon: Icons.auto_awesome_rounded,
      color: AppTheme.emerald600,
      tag: 'Dzikir',
    ),
    _DailyPracticeMenuItem(
      title: 'Wirid Setelah Shalat',
      subtitle: 'Bacaan wirid dan doa setelah shalat fardhu',
      icon: Icons.mosque_rounded,
      color: AppTheme.teal600,
      tag: 'Wirid',
    ),
    _DailyPracticeMenuItem(
      title: 'Shalawat & Tawasul',
      subtitle: 'Kumpulan bacaan shalawat Nabi dan tawasul',
      icon: Icons.menu_book_rounded,
      color: AppTheme.indigo500,
      tag: 'Shalawat',
    ),
    _DailyPracticeMenuItem(
      title: 'Tahlil & Doa Arwah',
      subtitle: 'Susunan bacaan tahlil dan doa untuk keluarga',
      icon: Icons.volunteer_activism_rounded,
      color: AppTheme.emerald700,
      tag: 'Tahlil',
    ),
  ];

  void _openMenu(BuildContext context, _DailyPracticeMenuItem item) {
    Widget destination;
    switch (item.title) {
      case 'Sirrun Najah Wa Salamah':
        destination = const SirrunNajahScreen();
        break;
      case 'Doa Orang Tua untuk Anak':
        destination = const ParentPrayersScreen();
        break;
      case 'Doa Sehari-hari':
        destination = const AmalanCollectionScreen(
          assetPath: 'assets/data/doa_sehari_hari.json',
          screenTitle: 'Doa Sehari-hari',
          prefPrefix: 'amalan_doa_sehari_hari',
        );
        break;
      case 'Dzikir Pagi & Petang':
        destination = const AmalanCollectionScreen(
          assetPath: 'assets/data/dzikir_pagi_petang.json',
          screenTitle: 'Dzikir Pagi & Petang',
          prefPrefix: 'amalan_dzikir_pagi_petang',
        );
        break;
      case 'Wirid Setelah Shalat':
        destination = const AmalanCollectionScreen(
          assetPath: 'assets/data/wirid_setelah_shalat.json',
          screenTitle: 'Wirid Setelah Shalat',
          prefPrefix: 'amalan_wirid_shalat',
        );
        break;
      case 'Shalawat & Tawasul':
        destination = const AmalanCollectionScreen(
          assetPath: 'assets/data/shalawat_dan_tawasul.json',
          screenTitle: 'Shalawat & Tawasul',
          prefPrefix: 'amalan_shalawat_tawasul',
        );
        break;
      case 'Tahlil & Doa Arwah':
      default:
        destination = const AmalanCollectionScreen(
          assetPath: 'assets/data/tahlil_dan_doa_arwah.json',
          screenTitle: 'Tahlil & Doa Arwah',
          prefPrefix: 'amalan_tahlil_arwah',
        );
        break;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Amalan Harian'),
        backgroundColor: AppTheme.emerald700,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.emerald800, AppTheme.emerald600],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // Banner Ringkas Amalan Harian (tanpa border radius)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.emerald800, AppTheme.emerald600],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amalan & Doa Harian',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Kumpulan bacaan doa, dzikir, dan wirid harian wali & santri',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Daftar Amalan',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.slate800,
              ),
            ),
          ),
          const SizedBox(height: 8),

          Material(
            color: Colors.white,
            child: Column(
              children: _menuItems
                  .map(
                    (item) => InkWell(
                      onTap: () => _openMenu(context, item),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.12),
                              ),
                              child: Icon(
                                item.icon,
                                color: item.color,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.title,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.slate900,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: item.color.withValues(alpha: 0.1),
                                        ),
                                        child: Text(
                                          item.tag,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: item.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.subtitle,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.slate500,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppTheme.slate400,
                              size: 22,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
