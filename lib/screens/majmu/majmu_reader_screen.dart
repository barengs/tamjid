import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/majmu_model.dart';
import '../../models/sirrun_najah_model.dart' show toArabicDigits;
import '../../widgets/quran_number_badge.dart';

class MajmuReaderScreen extends StatefulWidget {
  final MajmuDocument document;
  final int initialIndex;

  const MajmuReaderScreen({
    super.key,
    required this.document,
    required this.initialIndex,
  });

  @override
  State<MajmuReaderScreen> createState() => _MajmuReaderScreenState();
}

class _MajmuReaderScreenState extends State<MajmuReaderScreen> {
  static const String _prefLastSurahNum = 'majmu_last_surah_number';
  static const String _prefArabicSize = 'majmu_arabic_size';

  static const Color _mushafOuterBg = Color(0xFFF6F2E4);
  static const Color _mushafPaperBg = Color(0xFFFCFBF4);
  static const Color _mushafGold = Color(0xFFC5A355);

  final ScrollController _scrollController = ScrollController();

  late int _currentIndex;
  double _arabicFontSize = 26.0;

  MajmuSurah get _currentSurah => widget.document.allSurahs[_currentIndex];

  @override
  void initState() {
    super.initState();
    final maxIdx = widget.document.allSurahs.length - 1;
    _currentIndex = widget.initialIndex.clamp(0, maxIdx < 0 ? 0 : maxIdx);
    _loadPreferences();
    _saveLastSurah(_currentSurah.surahNumber);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _arabicFontSize =
            (prefs.getDouble(_prefArabicSize) ?? 26.0).clamp(20.0, 36.0);
      });
    } catch (_) {}
  }

  Future<void> _saveLastSurah(int surahNumber) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefLastSurahNum, surahNumber);
    } catch (_) {}
  }

  Future<void> _saveDisplayPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefArabicSize, _arabicFontSize);
    } catch (_) {}
  }

  void _goToIndex(int newIndex) {
    if (newIndex < 0 || newIndex >= widget.document.allSurahs.length) return;
    setState(() => _currentIndex = newIndex);
    _saveLastSurah(_currentSurah.surahNumber);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  TextStyle get _arabicStyle => TextStyle(
        fontFamily: 'AmiriQuran',
        fontSize: _arabicFontSize,
        height: 2.25,
        color: const Color(0xFF1A1D1A),
        fontWeight: FontWeight.w400,
        wordSpacing: 2.0,
      );

  double get _ayahBadgeSize => (_arabicFontSize * 1.05).clamp(24.0, 36.0);

  void _showQuickSurahSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.slate300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.emerald50,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Icon(
                      Icons.toc_rounded,
                      color: AppTheme.emerald700,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daftar Surah Majmu\' & Juz 30',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                          ),
                        ),
                        Text(
                          '${widget.document.totalSurahs} Surah Pilihan',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.slate500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppTheme.slate500),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.slate200),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  for (final cat in widget.document.categories) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.emerald50,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: AppTheme.emerald100),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                cat.title,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.emerald900,
                                ),
                              ),
                            ),
                            Text(
                              '${cat.surahs.length} Surah',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.emerald700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    for (final surah in cat.surahs) _buildTocRow(ctx, surah),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTocRow(BuildContext sheetCtx, MajmuSurah surah) {
    final idx = widget.document.allSurahs.indexWhere(
      (s) => s.surahNumber == surah.surahNumber && s.categoryId == surah.categoryId,
    );
    final isActive = idx == _currentIndex;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isActive ? AppTheme.emerald700 : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
          side: BorderSide(
            color: isActive ? AppTheme.emerald700 : AppTheme.slate200,
          ),
        ),
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5),
          ),
          leading: QuranNumberBadge(
            number: surah.surahNumber,
            size: 34,
            isInverted: isActive,
          ),
          title: Text(
            surah.name,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: isActive ? Colors.white : AppTheme.slate900,
            ),
          ),
          subtitle: Text(
            '${surah.meaning} • ${surah.totalAyahs} Ayat',
            style: TextStyle(
              fontSize: 11,
              color: isActive ? Colors.white70 : AppTheme.slate500,
            ),
          ),
          trailing: Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              surah.arabicName,
              style: TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: isActive ? Colors.white : AppTheme.emerald800,
              ),
            ),
          ),
          onTap: () {
            Navigator.pop(sheetCtx);
            if (idx >= 0) {
              _goToIndex(idx);
            }
          },
        ),
      ),
    );
  }

  void _showDisplaySettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.slate300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pengaturan Tampilan Al-Qur\'an',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.slate900,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ukuran Huruf Arab',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.slate800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.emerald50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${_arabicFontSize.round()} pt',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.emerald800,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _arabicFontSize,
                  min: 20,
                  max: 36,
                  divisions: 8,
                  activeColor: AppTheme.emerald600,
                  label: '${_arabicFontSize.round()} pt',
                  onChanged: (val) {
                    setModalState(() {});
                    setState(() => _arabicFontSize = val);
                    _saveDisplayPrefs();
                  },
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _mushafPaperBg,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: _mushafGold.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(
                            text: 'بِسْمِ اللَّهِ الرَّحْمٰنِ الرَّحِيمِ\u00A0',
                          ),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: QuranNumberBadge(
                              text: toArabicDigits(1),
                              size: _ayahBadgeSize,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: _arabicStyle,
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

  @override
  Widget build(BuildContext context) {
    final surah = _currentSurah;
    final total = widget.document.allSurahs.length;

    return Scaffold(
      backgroundColor: _mushafOuterBg,
      appBar: AppBar(
        backgroundColor: AppTheme.emerald700,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        centerTitle: false,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              surah.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'QS. ${surah.surahNumber} • ${surah.totalAyahs} Ayat • ${surah.revelationType}',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Daftar Surah',
            icon: const Icon(Icons.toc_rounded),
            onPressed: _showQuickSurahSheet,
          ),
          IconButton(
            tooltip: 'Ukuran Huruf',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: _showDisplaySettingsSheet,
          ),
        ],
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final minPageHeight =
              (constraints.maxHeight - 20).clamp(0.0, double.infinity);

          return SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(10),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minPageHeight),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _mushafPaperBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: AppTheme.emerald800.withValues(alpha: 0.7),
                    width: 1.8,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(
                      color: _mushafGold.withValues(alpha: 0.75),
                      width: 1.1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildMushafSurahHeader(surah),
                      if (surah.bismillah != null && surah.bismillah!.isNotEmpty)
                        _buildMushafBasmalah(surah.bismillah!)
                      else
                        const SizedBox(height: 14),
                      _buildContinuousMushafText(surah),
                      const SizedBox(height: 20),
                      Divider(
                        height: 1,
                        color: _mushafGold.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'QS. ${surah.surahNumber} • ${surah.name}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppTheme.slate200)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _currentIndex > 0
                      ? () => _goToIndex(_currentIndex - 1)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.emerald800,
                    side: BorderSide(
                      color: _currentIndex > 0
                          ? AppTheme.emerald600
                          : AppTheme.slate200,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: const Text(
                    'Sebelumnya',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _showQuickSurahSheet,
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald50,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: AppTheme.emerald100),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Daftar Surah',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.emerald700,
                        ),
                      ),
                      Text(
                        '${_currentIndex + 1} / $total',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.emerald900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _currentIndex < total - 1
                      ? () => _goToIndex(_currentIndex + 1)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.emerald600,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppTheme.slate200,
                    disabledForegroundColor: AppTheme.slate400,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const Text(
                    'Berikutnya',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMushafSurahHeader(MajmuSurah surah) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7F4),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: AppTheme.emerald700.withValues(alpha: 0.5),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Text(
            surah.revelationType,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.emerald800,
            ),
          ),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                surah.arabicName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 22,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.emerald900,
                  height: 1.65,
                ),
              ),
            ),
          ),
          Text(
            '${surah.totalAyahs} Ayat',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.emerald800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMushafBasmalah(String basmalah) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          basmalah,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'AmiriQuran',
            fontSize: (_arabicFontSize * 0.96).clamp(20.0, 34.0),
            fontWeight: FontWeight.w400,
            color: AppTheme.emerald900,
            height: 2.1,
          ),
        ),
      ),
    );
  }

  Widget _buildContinuousMushafText(MajmuSurah surah) {
    final badgeSize = _ayahBadgeSize;
    final spans = <InlineSpan>[];

    for (var i = 0; i < surah.ayahs.length; i++) {
      final ayah = surah.ayahs[i];
      final arabicText = ayah.arabic.replaceAll('\uFEFF', '');
      spans.add(TextSpan(text: arabicText));
      spans.add(const TextSpan(text: '\u00A0'));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: QuranNumberBadge(
              text: toArabicDigits(ayah.ayah),
              size: badgeSize,
            ),
          ),
        ),
      );
      if (i < surah.ayahs.length - 1) {
        spans.add(const TextSpan(text: '  '));
      }
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Text.rich(
        TextSpan(children: spans),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: _arabicStyle,
      ),
    );
  }
}
