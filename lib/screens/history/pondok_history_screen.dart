import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';

class _LineageEntry {
  final String name;
  final String period;
  final String role;
  final String relation;
  final String description;
  final Color accentColor;
  final bool isFounder;

  const _LineageEntry({
    required this.name,
    required this.period,
    required this.role,
    required this.relation,
    required this.description,
    required this.accentColor,
    this.isFounder = false,
  });
}

/// Halaman Sejarah Pondok Pesantren Miftahul Ulum Panyeppen & Silsilah Pendiri
class PondokHistoryScreen extends StatefulWidget {
  const PondokHistoryScreen({super.key});

  @override
  State<PondokHistoryScreen> createState() => _PondokHistoryScreenState();
}

class _PondokHistoryScreenState extends State<PondokHistoryScreen> {
  int _selectedTab = 0; // 0 = Sejarah Pondok, 1 = Silsilah Pendiri

  static const List<_LineageEntry> _lineageList = [
    _LineageEntry(
      name: 'RKH. Itsbat (Bujuk Itsbat)',
      period: 'Leluhur Utama',
      role: 'Sesepuh Bani Itsbat',
      relation: 'Ayahanda Pendiri Panyeppen',
      description:
          'Ulama sepuh kharismatik di Madura dan pendiri Pondok Pesantren Banyuanyar, Pamekasan. Beliau yang memerintahkan putranya, RKH. Nashruddin, untuk merintis wilayah dakwah baru yang diisyaratkan sebagai "pusar gunung".',
      accentColor: AppTheme.teal600,
    ),
    _LineageEntry(
      name: 'RKH. Nashruddin bin Itsbat',
      period: '1827 – 1909 M',
      role: 'Pendiri & Pengasuh I',
      relation: 'Putra RKH. Itsbat',
      description:
          'Membabat alas dan mendirikan Pondok Pesantren Miftahul Ulum Panyeppen pada tahun 1827 M setelah bertirakat (nyeppeh). Mengasuh pesantren selama ±82 tahun serta merintis beberapa pesantren lain seperti PP. Miftahul Ulum Bettet Pamekasan dan PP. Miftahul Ulum Banyuputih Kidul Lumajang.',
      accentColor: AppTheme.emerald700,
      isFounder: true,
    ),
    _LineageEntry(
      name: 'RKH. Shirojuddin bin Nashruddin',
      period: '1909 – 1912 M',
      role: 'Pengasuh II',
      relation: 'Putra RKH. Nashruddin',
      description:
          'Melanjutkan estafet kepemimpinan Pondok Pesantren Miftahul Ulum Panyeppen selama ±3 tahun sebelum kemudian hijrah ke Pamekasan untuk mengasuh Pondok Pesantren Miftahul Ulum Bettet.',
      accentColor: AppTheme.emerald600,
    ),
    _LineageEntry(
      name: 'RKH. Badruddin bin Nashruddin',
      period: '1912 – 1957 M',
      role: 'Pengasuh III',
      relation: 'Putra RKH. Nashruddin',
      description:
          'Memimpin dan mengembangkan Panyeppen selama ±45 tahun. Pada masa beliau sistem pendidikan klasikal (madrasah tingkat ibtidaiyah) mulai dirintis, serta turut membidani lahirnya PP. Kebun Baru (Palengaan) dan PP. Karang Durin (Sampang).',
      accentColor: AppTheme.indigo500,
    ),
    _LineageEntry(
      name: "RKH. Asy'ari Bashiruddin",
      period: '1957 – 1971 M',
      role: 'Pengasuh IV',
      relation: 'Menantu RKH. Badruddin',
      description:
          'Menjalankan amanah kepengasuhan sementara menjelang wafatnya RKH. Badruddin hingga putra RKH. Badruddin selesai menuntut ilmu, lalu beliau melanjutkan dakwah mengasuh Pondok Pesantren Kebun Baru.',
      accentColor: AppTheme.amber500,
    ),
    _LineageEntry(
      name: 'RKH. Moh. Muddatstsir Badruddin',
      period: '1971 M – Sekarang',
      role: 'Pengasuh V',
      relation: 'Putra RKH. Badruddin',
      description:
          'Setelah menimba ilmu di Pondok Pesantren Sidogiri Pasuruan, beliau memimpin pengembangan pesantren secara menyeluruh — mulai dari penataan kelembagaan, pendidikan formal, perguruan tinggi, hingga pemberdayaan ekonomi umat.',
      accentColor: AppTheme.emerald800,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Sejarah Pondok'),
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
        padding: const EdgeInsets.all(20),
        children: [
          // Hero Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.emerald800, AppTheme.emerald600],
              ),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.emerald700.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/logo.png',
                  width: 56,
                  height: 56,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pondok Pesantren Miftahul Ulum Panyeppen',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.25,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Didirikan 1827 M • Palengaan, Pamekasan, Madura',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tab Switcher: Sejarah Pondok vs Silsilah Pendiri
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.slate200,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedTab = 0),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedTab == 0
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: _selectedTab == 0
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.history_edu_rounded,
                            size: 16,
                            color: _selectedTab == 0
                                ? AppTheme.emerald700
                                : AppTheme.slate600,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Sejarah Pondok',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _selectedTab == 0
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: _selectedTab == 0
                                  ? AppTheme.emerald800
                                  : AppTheme.slate600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedTab = 1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedTab == 1
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: _selectedTab == 1
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.account_tree_rounded,
                            size: 16,
                            color: _selectedTab == 1
                                ? AppTheme.emerald700
                                : AppTheme.slate600,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Silsilah Pendiri',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _selectedTab == 1
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: _selectedTab == 1
                                  ? AppTheme.emerald800
                                  : AppTheme.slate600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_selectedTab == 0)
            _buildHistorySection()
          else
            _buildLineageSection(),
        ],
      ),
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StoryCard(
          icon: Icons.mosque_rounded,
          iconColor: AppTheme.emerald600,
          title: 'Asal-Usul & Berdirinya Panyeppen (1827 M)',
          paragraphs: const [
            'Pondok Pesantren Miftahul Ulum Panyeppen merupakan salah satu pesantren tertua dan terbesar di Pulau Madura. Pesantren ini berdiri pada tahun 1827 M di Desa Potoan Laok, Kecamatan Palengaan, Kabupaten Pamekasan (sekitar 11 km ke arah barat laut dari pusat kota Pamekasan).',
            'Berdirinya pesantren ini bermula ketika RKH. Nashruddin mendapat perintah dari ayahandanya, RKH. Itsbat (sesepuh Bani Itsbat sekaligus pendiri PP. Banyuanyar), untuk mencari wilayah baru yang diisyaratkan sebagai "pusar gunung" guna dijadikan pusat syiar Islam.',
            'Setelah menelusuri hutan dan semak belukar yang lebat, beliau menemukan lokasi yang dituju lalu bertirakat (nyeppeh / menyepi) di atas sehelai tikar. Di tengah tirakatnya, sebutir buah jambu jatuh tepat di pangkuannya sebagai isyaroh (tanda restu) bahwa kawasan tersebut penuh keberkahan. Beliau pun membabat alas dan mendirikan tempat mengaji. Dari kata nyeppeh inilah wilayah tersebut dikenal dengan nama Panyeppen.',
          ],
        ),
        const SizedBox(height: 14),
        _StoryCard(
          icon: Icons.school_rounded,
          iconColor: AppTheme.indigo500,
          title: 'Perkembangan Pendidikan & Peran Umat',
          paragraphs: const [
            'Sejak awal berdiri, Panyeppen berpegang teguh pada tradisi keilmuan Ahlus Sunnah wal Jamaah dengan kajian kitab-kitab salaf (turats), pembinaan akhlak, serta kemandirian santri.',
            'Pada masa kepengasuhan RKH. Badruddin bin Nashruddin, sistem pembelajaran mulai ditata secara klasikal (madrasah ibtidaiyah). Selanjutnya di bawah kepemimpinan RKH. Moh. Muddatstsir Badruddin, pesantren berkembang pesat dengan penataan kelembagaan modern, pendidikan formal, perguruan tinggi, serta unit pemberdayaan ekonomi umat.',
            'Dari rahim Pondok Pesantren Miftahul Ulum Panyeppen lahir ribuan alumni dan ulama yang turut mendirikan serta mengasuh berbagai pesantren cabang dan majelis taklim di Madura maupun luar daerah.',
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppTheme.teal600,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Profil Singkat Pesantren',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.slate900,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Divider(height: 1, color: AppTheme.slate100),
              SizedBox(height: 12),
              _ProfileInfoRow(
                label: 'Nama Lengkap',
                value: 'Pondok Pesantren Miftahul Ulum Panyeppen',
              ),
              SizedBox(height: 8),
              _ProfileInfoRow(
                label: 'Tahun Berdiri',
                value: '1827 M',
              ),
              SizedBox(height: 8),
              _ProfileInfoRow(
                label: 'Pendiri',
                value: 'RKH. Nashruddin bin Itsbat',
              ),
              SizedBox(height: 8),
              _ProfileInfoRow(
                label: 'Alamat',
                value:
                    "Jl. Poto'an Laok, Kec. Palengaan, KM. 11 Pamekasan 69362",
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLineageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.emerald50,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.emerald100),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.account_tree_rounded,
                size: 18,
                color: AppTheme.emerald700,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sanad keluarga dan estafet kepengasuhan Pondok Pesantren Miftahul Ulum Panyeppen berasal dari dzurriyah Bani Itsbat dari masa ke masa.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.emerald900,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        ...List.generate(_lineageList.length, (index) {
          final entry = _lineageList[index];
          final isLast = index == _lineageList.length - 1;

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kolom Garis & Titik Timeline
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: entry.accentColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: entry.accentColor.withValues(alpha: 0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 2.5,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.slate300,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Kartu Detail Pengasuh / Pendiri
                Expanded(
                  child: Container(
                    margin: EdgeInsets.only(bottom: isLast ? 4 : 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: entry.isFounder
                            ? AppTheme.emerald500
                            : AppTheme.slate200,
                        width: entry.isFounder ? 1.4 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.025),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _TimelineBadge(
                              label: entry.role,
                              bgColor: entry.accentColor.withValues(alpha: 0.12),
                              textColor: entry.accentColor,
                            ),
                            _TimelineBadge(
                              label: entry.period,
                              bgColor: AppTheme.slate100,
                              textColor: AppTheme.slate700,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          entry.name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.relation,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: entry.accentColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          entry.description,
                          style: const TextStyle(
                            fontSize: 12.2,
                            color: AppTheme.slate600,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _StoryCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final List<String> paragraphs;

  const _StoryCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.paragraphs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.slate900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.slate100),
          const SizedBox(height: 12),
          ...List.generate(paragraphs.length, (i) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: i == paragraphs.length - 1 ? 0 : 10,
              ),
              child: Text(
                paragraphs[i],
                textAlign: TextAlign.justify,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.slate700,
                  height: 1.55,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.slate500),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.slate800,
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _TimelineBadge({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
