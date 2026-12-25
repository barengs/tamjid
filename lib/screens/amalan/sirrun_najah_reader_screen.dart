import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/sirrun_najah_model.dart';
import '../../widgets/quran_number_badge.dart';

class SirrunNajahReaderScreen extends StatefulWidget {
  final SirrunNajahDocument document;
  final int initialGlobalIndex;

  const SirrunNajahReaderScreen({
    super.key,
    required this.document,
    required this.initialGlobalIndex,
  });

  @override
  State<SirrunNajahReaderScreen> createState() => _SirrunNajahReaderScreenState();
}

class _SirrunNajahReaderScreenState extends State<SirrunNajahReaderScreen> {
  static const String _prefLastSectionId = 'sirrun_najah_last_section_id';
  static const String _prefArabicSize = 'sirrun_najah_arabic_size';
  static const String _prefShowTranslation = 'sirrun_najah_show_translation';
  static const String _prefShowPegon = 'sirrun_najah_show_pegon';

  final ScrollController _scrollController = ScrollController();

  late int _currentIndex;
  double _arabicFontSize = 26.0;
  bool _showTranslation = true;
  bool _showPegon = true;

  // Interactive dzikir counters keyed by "<sectionId>_<itemKey>"
  final Map<String, int> _dzikirCounts = {};
  final Map<String, int> _selectedTargetOptions = {};

  SirrunNajahFlatEntry get _currentEntry =>
      widget.document.flatEntries[_currentIndex];

  @override
  void initState() {
    super.initState();
    final maxIdx = widget.document.flatEntries.length - 1;
    _currentIndex = widget.initialGlobalIndex.clamp(0, maxIdx < 0 ? 0 : maxIdx);
    _loadPreferences();
    _saveLastSection(_currentEntry.section.id);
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
        _showTranslation = prefs.getBool(_prefShowTranslation) ?? true;
        _showPegon = prefs.getBool(_prefShowPegon) ?? true;
      });
    } catch (_) {
      // Abaikan jika SharedPreferences belum tersedia di lingkungan test
    }
  }

  Future<void> _saveLastSection(String sectionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLastSectionId, sectionId);
    } catch (_) {
      // Abaikan jika gagal menyimpan preferensi
    }
  }

  Future<void> _saveReadingPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefArabicSize, _arabicFontSize);
      await prefs.setBool(_prefShowTranslation, _showTranslation);
      await prefs.setBool(_prefShowPegon, _showPegon);
    } catch (_) {}
  }

  Future<void> _toggleShowTranslation() async {
    setState(() => _showTranslation = !_showTranslation);
    await _saveReadingPrefs();
  }

  Future<void> _toggleShowPegon() async {
    setState(() => _showPegon = !_showPegon);
    await _saveReadingPrefs();
  }

  void _goToIndex(int newIndex) {
    if (newIndex < 0 || newIndex >= widget.document.flatEntries.length) return;
    setState(() {
      _currentIndex = newIndex;
    });
    _saveLastSection(_currentEntry.section.id);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  TextStyle get _arabicStyle => TextStyle(
        fontFamily: 'AmiriQuran',
        fontSize: _arabicFontSize,
        height: 2.25,
        color: AppTheme.slate900,
        fontWeight: FontWeight.w400,
        wordSpacing: 2.0,
      );

  TextStyle get _pegonStyle => TextStyle(
        fontFamily: 'AmiriQuran',
        fontSize: (_arabicFontSize - 4).clamp(16.0, 30.0),
        height: 2.1,
        color: AppTheme.emerald900,
        fontWeight: FontWeight.w400,
      );

  Widget _rtlArabicText(
    String text, {
    TextStyle? style,
    TextAlign textAlign = TextAlign.right,
  }) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SelectableText(
        text,
        textAlign: textAlign,
        style: style ?? _arabicStyle,
      ),
    );
  }

  Widget _rtlArabicHighlightedText(
    String text,
    List<Map<String, dynamic>> highlights, {
    TextStyle? style,
    TextAlign textAlign = TextAlign.right,
  }) {
    final baseStyle = style ?? _arabicStyle;
    if (highlights.isEmpty) {
      return _rtlArabicText(text, style: baseStyle, textAlign: textAlign);
    }

    final spans = <InlineSpan>[];
    var cursor = 0;

    while (cursor < text.length) {
      int bestStart = -1;
      String? bestNeedle;
      String? bestColorKey;

      for (final h in highlights) {
        final needle = (h['text'] ?? '').toString();
        if (needle.isEmpty) continue;
        final idx = text.indexOf(needle, cursor);
        if (idx >= 0 && (bestStart == -1 || idx < bestStart)) {
          bestStart = idx;
          bestNeedle = needle;
          bestColorKey = (h['color'] ?? 'emerald').toString();
        }
      }

      if (bestStart == -1 || bestNeedle == null) {
        spans.add(TextSpan(text: text.substring(cursor), style: baseStyle));
        break;
      }

      if (bestStart > cursor) {
        spans.add(
          TextSpan(text: text.substring(cursor, bestStart), style: baseStyle),
        );
      }

      final Color fgColor;
      final Color bgColor;
      switch (bestColorKey) {
        case 'amber':
          fgColor = const Color(0xFFB45309);
          bgColor = const Color(0xFFFEF3C7);
          break;
        case 'indigo':
          fgColor = const Color(0xFF4338CA);
          bgColor = const Color(0xFFE0E7FF);
          break;
        default:
          fgColor = AppTheme.emerald700;
          bgColor = AppTheme.emerald50;
      }

      spans.add(
        TextSpan(
          text: bestNeedle,
          style: baseStyle.copyWith(
            color: fgColor,
            backgroundColor: bgColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

      cursor = bestStart + bestNeedle.length;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SelectableText.rich(
        TextSpan(style: baseStyle, children: spans),
        textAlign: textAlign,
        style: baseStyle,
      ),
    );
  }

  Widget _buildTasbihCounterBar({
    required String counterKey,
    required int targetCount,
    String label = 'Hitungan Bacaan',
  }) {
    final currentCount = _dzikirCounts[counterKey] ?? 0;
    final done = currentCount >= targetCount;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: done ? AppTheme.emerald50 : AppTheme.slate50,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: done ? AppTheme.emerald400 : AppTheme.slate200,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$label: $currentCount / $targetCount',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: done ? AppTheme.emerald800 : AppTheme.slate700,
              ),
            ),
          ),
          if (currentCount > 0)
            IconButton(
              tooltip: 'Reset hitungan',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 18,
                color: AppTheme.slate500,
              ),
              onPressed: () => setState(() => _dzikirCounts[counterKey] = 0),
            ),
          ElevatedButton(
            onPressed: () =>
                setState(() => _dzikirCounts[counterKey] = currentCount + 1),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.emerald600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              minimumSize: const Size(0, 32),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            child: const Text(
              '+1 Baca',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickTocSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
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
                          'Daftar Isi Cepat',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                          ),
                        ),
                        Text(
                          '${widget.document.books.length} Kitab • ${widget.document.flatEntries.length} Bagian',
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
                children: _buildTocGroups(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTocGroups(BuildContext sheetCtx) {
    final widgets = <Widget>[];
    for (final book in widget.document.books) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.emerald50,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: AppTheme.emerald100),
            ),
            child: Row(
              children: [
                Text(
                  'Kitab ${book.number}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.emerald800,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    book.title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emerald900,
                    ),
                  ),
                ),
                Text(
                  'Hal. ${book.pageRange}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.emerald700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final entries = widget.document.flatEntries
          .where((e) => e.book.id == book.id)
          .toList();
      for (final entry in entries) {
        final isActive = entry.globalIndex == _currentIndex;
        widgets.add(
          Padding(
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
                number: entry.globalIndex + 1,
                size: 34,
                isInverted: isActive,
              ),
              title: Text(
                entry.section.title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isActive ? Colors.white : AppTheme.slate900,
                ),
              ),
              subtitle: Text(
                'Hal. ${entry.section.pageRange} • ${entry.section.badgeLabel}',
                style: TextStyle(
                  fontSize: 11,
                  color: isActive ? Colors.white70 : AppTheme.slate500,
                ),
              ),
              trailing: isActive
                  ? const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 20,
                    )
                  : const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.slate400,
                      size: 18,
                    ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _goToIndex(entry.globalIndex);
              },
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  void _showSettingsSheet() {
    showModalBottomSheet(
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
                  'Pengaturan Tampilan Bacaan',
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
                    _saveReadingPrefs();
                  },
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.slate50,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: AppTheme.slate200),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      'بِسْمِ اللَّهِ الرَّحْمٰنِ الرَّحِيمِ',
                      textAlign: TextAlign.center,
                      style: _arabicStyle,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppTheme.emerald600,
                  title: const Text(
                    'Terjemahan & Keterangan Indonesia',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.slate800,
                    ),
                  ),
                  value: _showTranslation,
                  onChanged: (val) {
                    setModalState(() {});
                    setState(() => _showTranslation = val);
                    _saveReadingPrefs();
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppTheme.emerald600,
                  title: const Text(
                    'Teks Arab Pegon',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.slate800,
                    ),
                  ),
                  subtitle: const Text(
                    'Tampilkan catatan beraksara Pegon dari kitab asli',
                    style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                  ),
                  value: _showPegon,
                  onChanged: (val) {
                    setModalState(() {});
                    setState(() => _showPegon = val);
                    _saveReadingPrefs();
                  },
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
    final entry = _currentEntry;
    final total = widget.document.flatEntries.length;

    return Scaffold(
      backgroundColor: AppTheme.slate50,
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
              entry.section.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Kitab ${entry.book.number} • Hal. ${entry.section.pageRange}',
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
            tooltip: _showTranslation
                ? 'Sembunyikan terjemah'
                : 'Tampilkan terjemah',
            icon: Icon(
              _showTranslation
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
            ),
            onPressed: _toggleShowTranslation,
          ),
          IconButton(
            tooltip: 'Daftar Isi Cepat',
            icon: const Icon(Icons.toc_rounded),
            onPressed: _showQuickTocSheet,
          ),
          IconButton(
            tooltip: 'Pengaturan Tampilan',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: _showSettingsSheet,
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
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _buildSectionHeaderCard(entry),
          const SizedBox(height: 12),
          _buildQuickShowHideBar(),
          const SizedBox(height: 14),
          ..._buildSectionBody(entry.section),
        ],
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
                onTap: _showQuickTocSheet,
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
                        'Daftar Isi',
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

  Widget _buildQuickShowHideBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Row(
        children: [
          const Text(
            'Tampilkan:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.slate600,
            ),
          ),
          const SizedBox(width: 8),
          _showHideTogglePill(
            label: 'Terjemah',
            isVisible: _showTranslation,
            onTap: _toggleShowTranslation,
          ),
          const SizedBox(width: 8),
          _showHideTogglePill(
            label: 'Pegon',
            isVisible: _showPegon,
            onTap: _toggleShowPegon,
          ),
        ],
      ),
    );
  }

  Widget _showHideTogglePill({
    required String label,
    required bool isVisible,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isVisible ? AppTheme.emerald50 : AppTheme.slate100,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: isVisible ? AppTheme.emerald400 : AppTheme.slate300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isVisible
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              size: 16,
              color: isVisible ? AppTheme.emerald800 : AppTheme.slate500,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isVisible ? AppTheme.emerald900 : AppTheme.slate600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeaderCard(SirrunNajahFlatEntry entry) {
    final sec = entry.section;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.emerald900, AppTheme.emerald700],
        ),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emerald800.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Kitab ${entry.book.number} • Hal. ${sec.pageRange}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  sec.badgeLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (sec.arabicTitle.isNotEmpty) ...[
            const SizedBox(height: 12),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                sec.arabicTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 22,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                  height: 1.8,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            sec.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          if (sec.raw['subtitle_pegon'] != null && _showPegon) ...[
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                sec.raw['subtitle_pegon'].toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white70,
                  height: 1.7,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildSectionBody(SirrunNajahSection sec) {
    switch (sec.type) {
      case 'surah':
        return _buildSurahBody(sec);
      case 'verses':
        return _buildVersesBody(sec);
      case 'instruction':
        return _buildInstructionBody(sec);
      case 'tawasul':
        return _buildTawasulBody(sec);
      case 'doa':
        return _buildDoaBody(sec);
      case 'hizib':
        return _buildHizibBody(sec);
      case 'wirid':
        return _buildWiridBody(sec);
      case 'ijazah_list':
        return _buildIjazahBody(sec);
      default:
        return _buildArticleBody(sec);
    }
  }

  Widget _buildBasmalahBanner(String? basmalah) {
    if (basmalah == null || basmalah.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.emerald100),
      ),
      child: _rtlArabicText(
        basmalah,
        textAlign: TextAlign.center,
        style: _arabicStyle.copyWith(
          color: AppTheme.emerald900,
        ),
      ),
    );
  }

  Widget _buildInfoNoteBox(String text, {bool isWarning = false}) {
    final bg = isWarning
        ? AppTheme.amber500.withValues(alpha: 0.12)
        : AppTheme.emerald50;
    final border = isWarning
        ? AppTheme.amber500.withValues(alpha: 0.35)
        : AppTheme.emerald100;
    final fg = isWarning ? const Color(0xFF92400E) : AppTheme.emerald900;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWarning ? Icons.info_outline_rounded : Icons.lightbulb_outline_rounded,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPegonIndBox({
    String? pegon,
    String? indonesian,
    bool amber = false,
  }) {
    final hasPegon = _showPegon && pegon != null && pegon.trim().isNotEmpty;
    final hasInd =
        _showTranslation && indonesian != null && indonesian.trim().isNotEmpty;
    if (!hasPegon && !hasInd) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: amber
            ? AppTheme.amber500.withValues(alpha: 0.1)
            : AppTheme.emerald50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: amber
              ? AppTheme.amber500.withValues(alpha: 0.35)
              : AppTheme.emerald100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasPegon) _rtlArabicText(pegon, style: _pegonStyle),
          if (hasPegon && hasInd) const SizedBox(height: 8),
          if (hasInd)
            Text(
              indonesian,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.slate700,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAyahCard(
    Map<String, dynamic> ayah, {
    String? subtitleOverride,
  }) {
    final ayahNum = (ayah['ayah'] as num?)?.toInt();
    final arabic = (ayah['arabic'] ?? '').toString();
    final translation = (ayah['translation'] ?? '').toString();
    final surahName = ayah['surah_name']?.toString();
    final surahNum = (ayah['surah'] as num?)?.toInt();
    final prefix = ayah['prefix']?.toString();
    final note = ayah['note']?.toString();

    final badgeText = subtitleOverride ??
        (surahName != null && ayahNum != null
            ? '$surahName : $ayahNum'
            : (surahNum != null && ayahNum != null
                ? 'QS $surahNum : $ayahNum'
                : (ayahNum != null ? 'Ayat $ayahNum' : '')));

    final formattedArabic =
        ayahNum != null ? '$arabic  ﴿${toArabicDigits(ayahNum)}﴾' : arabic;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (badgeText.isNotEmpty)
            Row(
              children: [
                if (ayahNum != null) ...[
                  QuranNumberBadge(
                    number: ayahNum,
                    size: 30,
                  ),
                  const SizedBox(width: 8),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emerald800,
                    ),
                  ),
                ),
                if (ayah['is_partial'] == true) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.slate100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Penggalan Ayat',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.slate600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          if (prefix != null && prefix.isNotEmpty) ...[
            const SizedBox(height: 10),
            _rtlArabicText(
              prefix,
              style: _arabicStyle.copyWith(
                fontSize: (_arabicFontSize - 4).clamp(16.0, 28.0),
                color: AppTheme.emerald700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          _rtlArabicText(formattedArabic),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildInfoNoteBox(note, isWarning: true),
          ],
          if (_showTranslation && translation.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppTheme.slate100),
            const SizedBox(height: 10),
            Text(
              translation,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: AppTheme.slate600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildSurahBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    final notes = (sec.raw['notes'] as List? ?? [])
        .map((e) => e.toString())
        .where((e) => e.trim().isNotEmpty)
        .toList();
    for (final note in notes) {
      widgets.add(_buildInfoNoteBox(note, isWarning: true));
    }

    widgets.add(_buildBasmalahBanner(sec.bismillah));

    final ayahs = (sec.raw['ayahs'] as List? ?? []);
    for (final rawAyah in ayahs) {
      if (rawAyah is Map) {
        widgets.add(_buildAyahCard(Map<String, dynamic>.from(rawAyah)));
      }
    }

    final closing = sec.raw['closing'];
    if (closing is Map) {
      final cMap = Map<String, dynamic>.from(closing);
      final cArabic = (cMap['arabic'] ?? '').toString();
      final cTrans = (cMap['translation'] ?? '').toString();
      if (cArabic.isNotEmpty) {
        widgets.add(
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.emerald50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.emerald100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _rtlArabicText(
                  cArabic,
                  textAlign: TextAlign.center,
                  style: _arabicStyle.copyWith(color: AppTheme.emerald900),
                ),
                if (_showTranslation && cTrans.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    cTrans,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.emerald800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }
    }
    return widgets;
  }

  List<Widget> _buildVersesBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    widgets.add(_buildBasmalahBanner(sec.bismillah));

    final groups = sec.raw['groups'] as List?;
    if (groups != null) {
      for (final rawGroup in groups) {
        if (rawGroup is! Map) continue;
        final g = Map<String, dynamic>.from(rawGroup);
        final groupNum = (g['number'] as num?)?.toInt() ?? 0;
        final title = (g['title'] ?? '').toString();
        final pageRange = (g['page_range'] ?? '').toString();
        final note = g['note']?.toString();
        final groupBasmalah = g['bismillah']?.toString();
        final prefixMap = g['prefix'] is Map
            ? Map<String, dynamic>.from(g['prefix'] as Map)
            : null;

        widgets.add(
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.slate200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    QuranNumberBadge(
                      number: groupNum,
                      size: 34,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.slate900,
                        ),
                      ),
                    ),
                    if (pageRange.isNotEmpty)
                      Text(
                        'Hal. $pageRange',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.slate500,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                if (prefixMap != null &&
                    (prefixMap['arabic'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.emerald50,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.emerald100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (((prefixMap['repeat'] as num?)?.toInt() ?? 1) > 1)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.emerald700,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Baca ${prefixMap['repeat']}×',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        _rtlArabicText(
                          prefixMap['arabic'].toString(),
                          style: _arabicStyle.copyWith(
                            color: AppTheme.emerald900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (groupBasmalah != null && groupBasmalah.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _buildBasmalahBanner(groupBasmalah),
                ],
                const SizedBox(height: 10),
                for (final rawAyah in (g['ayahs'] as List? ?? []))
                  if (rawAyah is Map)
                    _buildAyahCard(Map<String, dynamic>.from(rawAyah)),
                if (note != null && note.isNotEmpty)
                  _buildInfoNoteBox(note, isWarning: true),
              ],
            ),
          ),
        );
      }
      return widgets;
    }

    final verses = sec.raw['verses'] as List? ?? [];
    for (final rawV in verses) {
      if (rawV is Map) {
        final v = Map<String, dynamic>.from(rawV);
        final verseNum = (v['number'] as num?)?.toInt();
        final sName = v['surah_name']?.toString();
        final aNum = (v['ayah'] as num?)?.toInt();
        final label = (verseNum != null && sName != null && aNum != null)
            ? '$verseNum. QS $sName : $aNum'
            : null;
        widgets.add(_buildAyahCard(v, subtitleOverride: label));
      }
    }
    return widgets;
  }

  List<Widget> _buildInstructionBody(SirrunNajahSection sec) {
    final items = sec.raw['items'] as List? ?? [];
    final widgets = <Widget>[];
    for (final rawItem in items) {
      if (rawItem is! Map) continue;
      final item = Map<String, dynamic>.from(rawItem);
      final stepNum = (item['number'] as num?)?.toInt() ?? 0;
      final pegon = item['pegon']?.toString();
      final ind = (item['indonesian'] ?? '').toString();

      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              QuranNumberBadge(
                number: stepNum,
                size: 34,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_showPegon && pegon != null && pegon.isNotEmpty) ...[
                      _rtlArabicText(pegon, style: _pegonStyle),
                      if (ind.isNotEmpty) const SizedBox(height: 8),
                    ],
                    if (ind.isNotEmpty)
                      Text(
                        ind,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.55,
                          color: AppTheme.slate700,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  List<Widget> _buildTawasulBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    widgets.add(_buildBasmalahBanner(sec.bismillah));

    // Struktur Book 1: items[]
    final items = sec.raw['items'] as List?;
    if (items != null) {
      for (final rawItem in items) {
        if (rawItem is! Map) continue;
        final item = Map<String, dynamic>.from(rawItem);
        final hadhorohNum = (item['number'] as num?)?.toInt() ?? 0;
        final title = (item['title'] ?? '').toString();
        final arabic = (item['arabic'] ?? '').toString();
        final trans = (item['translation'] ?? '').toString();
        widgets.add(
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.slate200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.emerald700,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Hadhoroh $hadhorohNum',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.slate900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _rtlArabicText(arabic),
                if (_showTranslation && trans.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppTheme.slate100),
                  const SizedBox(height: 10),
                  Text(
                    trans,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: AppTheme.slate600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }
      return widgets;
    }

    // Struktur Book 4: pembukaan-dan-tawasul-awrad
    final openingVerses = sec.raw['opening_verses'] as List? ?? [];
    for (final rawV in openingVerses) {
      if (rawV is Map) {
        widgets.add(_buildAyahCard(Map<String, dynamic>.from(rawV)));
      }
    }

    final hadith = sec.raw['hadith_niat'];
    if (hadith is Map) {
      final h = Map<String, dynamic>.from(hadith);
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.emerald50,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.emerald100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _rtlArabicText((h['arabic'] ?? '').toString()),
              if (_showTranslation && (h['translation'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  h['translation'].toString(),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.emerald900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final tawasulArabic = sec.raw['tawasul_arabic']?.toString();
    if (tawasulArabic != null && tawasulArabic.isNotEmpty) {
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: _rtlArabicText(tawasulArabic),
        ),
      );
    }

    final closingInst = sec.raw['closing_instruction'];
    if (closingInst is Map) {
      final c = Map<String, dynamic>.from(closingInst);
      widgets.add(
        _buildPegonIndBox(
          pegon: c['pegon']?.toString(),
          indonesian: c['indonesian']?.toString(),
        ),
      );
    }
    return widgets;
  }

  List<Widget> _buildDoaBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    final inst = sec.raw['instruction'];
    if (inst is Map) {
      final m = Map<String, dynamic>.from(inst);
      widgets.add(
        _buildPegonIndBox(
          pegon: m['pegon']?.toString(),
          indonesian: m['indonesian']?.toString(),
        ),
      );
    }
    widgets.add(_buildBasmalahBanner(sec.bismillah));

    final items = sec.raw['items'] as List? ?? [];
    for (final rawItem in items) {
      if (rawItem is! Map) continue;
      final item = Map<String, dynamic>.from(rawItem);
      final title = item['title']?.toString();
      final repeat = (item['repeat'] as num?)?.toInt();
      final arabic = (item['arabic'] ?? '').toString();
      final trans = item['translation']?.toString();
      final note = item['note']?.toString();
      final repeatTail = item['repeat_tail'] is Map
          ? Map<String, dynamic>.from(item['repeat_tail'] as Map)
          : null;

      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if ((title != null && title.isNotEmpty) ||
                  (repeat != null && repeat > 1) ||
                  repeatTail != null) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (title != null && title.isNotEmpty)
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.emerald800,
                        ),
                      ),
                    if (repeat != null && repeat > 1)
                      _repeatChip('$repeat×'),
                    if (repeatTail != null)
                      _repeatChip(
                        'Akhiran ${repeatTail['repeat']}×',
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              _rtlArabicText(arabic),
              if (repeat != null && repeat > 1)
                _buildTasbihCounterBar(
                  counterKey: '${sec.id}_doa_${item['id'] ?? title ?? arabic.hashCode}',
                  targetCount: repeat,
                  label: 'Hitungan Bacaan',
                ),
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: 10),
                _buildInfoNoteBox(note, isWarning: true),
              ],
              if (_showTranslation && trans != null && trans.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppTheme.slate100),
                const SizedBox(height: 10),
                Text(
                  trans,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppTheme.slate600,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  List<Widget> _buildHizibBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    widgets.add(_buildBasmalahBanner(sec.bismillah));

    final items = sec.raw['items'] as List? ?? [];
    for (final rawItem in items) {
      if (rawItem is! Map) continue;
      final item = Map<String, dynamic>.from(rawItem);
      final partNum = (item['number'] as num?)?.toInt() ?? 0;
      final repeat = (item['repeat'] as num?)?.toInt() ?? 1;
      final tasbihTarget = (item['tasbih_target'] as num?)?.toInt() ?? repeat;
      final arabic = (item['arabic'] ?? '').toString();
      final note = item['note']?.toString();
      final instPegon = item['instruction_pegon']?.toString();
      final instInd = item['instruction_indonesian']?.toString();
      final rawHighlights = item['highlights'] as List?;
      final highlights = rawHighlights
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          const <Map<String, dynamic>>[];

      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.slate100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Bagian $partNum',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.slate700,
                      ),
                    ),
                  ),
                  if (repeat > 1) ...[
                    const SizedBox(width: 8),
                    _repeatChip('Baca $repeat×'),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              highlights.isNotEmpty
                  ? _rtlArabicHighlightedText(arabic, highlights)
                  : _rtlArabicText(arabic),
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: 10),
                _buildInfoNoteBox(note),
              ],
              if (tasbihTarget > 1)
                _buildTasbihCounterBar(
                  counterKey: '${sec.id}_hizib_$partNum',
                  targetCount: tasbihTarget,
                  label: repeat > 1
                      ? 'Hitungan Tasbih'
                      : 'Hitungan Lafaz (حٰم)',
                ),
              if ((instPegon != null && instPegon.isNotEmpty) ||
                  (instInd != null && instInd.isNotEmpty)) ...[
                const SizedBox(height: 10),
                _buildPegonIndBox(
                  pegon: instPegon,
                  indonesian: instInd,
                  amber: true,
                ),
              ],
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  List<Widget> _buildWiridBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    final items = sec.raw['items'] as List? ?? [];

    for (var i = 0; i < items.length; i++) {
      final rawItem = items[i];
      if (rawItem is! Map) continue;
      final item = Map<String, dynamic>.from(rawItem);
      final wiridNum = (item['number'] as num?)?.toInt() ?? (i + 1);
      final key = '${sec.id}_$wiridNum';
      final title = item['title']?.toString();
      final instPegon = item['instruction_pegon']?.toString();
      final instInd = item['instruction_indonesian']?.toString();
      final arabic = (item['arabic'] ?? '').toString();
      final trans = item['translation']?.toString();
      final note = item['note']?.toString();
      final followupArabic = item['followup_arabic']?.toString();
      final followupTrans = item['followup_translation']?.toString();
      final followupRepeat = (item['followup_repeat'] as num?)?.toInt();

      final repeatOptionsRaw = item['repeat_options'] as List?;
      final repeatOptions = repeatOptionsRaw
          ?.map((e) => (e as num).toInt())
          .toList();
      final singleRepeat = (item['repeat'] as num?)?.toInt();
      final targetCount = repeatOptions != null && repeatOptions.isNotEmpty
          ? (_selectedTargetOptions[key] ?? repeatOptions.first)
          : (singleRepeat ?? 1);
      final currentCount = _dzikirCounts[key] ?? 0;

      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: currentCount >= targetCount && targetCount > 1
                  ? AppTheme.emerald500
                  : AppTheme.slate200,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPegonIndBox(pegon: instPegon, indonesian: instInd),
              Row(
                children: [
                  QuranNumberBadge(
                    number: wiridNum,
                    size: 34,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title ?? 'Bacaan $wiridNum',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                  ),
                  if (repeatOptions != null && repeatOptions.isNotEmpty)
                    Wrap(
                      spacing: 4,
                      children: repeatOptions.map((opt) {
                        final selected = targetCount == opt;
                        return InkWell(
                          onTap: () => setState(
                            () => _selectedTargetOptions[key] = opt,
                          ),
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.emerald700
                                  : AppTheme.slate100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '$opt×',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: selected ? Colors.white : AppTheme.slate700,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  else if (targetCount > 1)
                    _repeatChip('$targetCount×'),
                ],
              ),
              const SizedBox(height: 12),
              _rtlArabicText(arabic),
              if (followupArabic != null && followupArabic.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.slate50,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: AppTheme.slate200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (followupRepeat != null && followupRepeat > 1)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _repeatChip('Lanjutan $followupRepeat×'),
                          ),
                        ),
                      _rtlArabicText(followupArabic),
                      if (_showTranslation &&
                          followupTrans != null &&
                          followupTrans.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          followupTrans,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: AppTheme.slate600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (_showTranslation && trans != null && trans.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppTheme.slate100),
                const SizedBox(height: 10),
                Text(
                  trans,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppTheme.slate600,
                  ),
                ),
              ],
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: 10),
                _buildInfoNoteBox(note),
              ],
              if (targetCount > 1) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: currentCount >= targetCount
                        ? AppTheme.emerald50
                        : AppTheme.slate50,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: currentCount >= targetCount
                          ? AppTheme.emerald400
                          : AppTheme.slate200,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Hitungan Dzikir: $currentCount / $targetCount',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: currentCount >= targetCount
                                ? AppTheme.emerald800
                                : AppTheme.slate700,
                          ),
                        ),
                      ),
                      if (currentCount > 0)
                        IconButton(
                          tooltip: 'Reset hitungan',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.refresh_rounded,
                            size: 18,
                            color: AppTheme.slate500,
                          ),
                          onPressed: () =>
                              setState(() => _dzikirCounts[key] = 0),
                        ),
                      ElevatedButton(
                        onPressed: () => setState(
                          () => _dzikirCounts[key] = currentCount + 1,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.emerald600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: const Text(
                          '+1 Baca',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final colophon = sec.raw['colophon']?.toString();
    if (colophon != null && colophon.isNotEmpty) {
      widgets.add(
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.emerald50,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.emerald100),
          ),
          child: Text(
            colophon,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.emerald900,
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  List<Widget> _buildIjazahBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    final items = sec.raw['items'] as List? ?? [];

    for (final rawItem in items) {
      if (rawItem is! Map) continue;
      final item = Map<String, dynamic>.from(rawItem);
      final ijazahNum = (item['number'] as num?)?.toInt() ?? 0;
      final title = (item['title'] ?? '').toString();
      final sanad = (item['sanad'] ?? '').toString();
      final pageRange = (item['page_range'] ?? '').toString();
      final repeat = (item['repeat'] as num?)?.toInt();
      final arabic = (item['arabic'] ?? '').toString();
      final fatihahText = item['fatihah_text']?.toString();
      final notePegon = item['note_pegon']?.toString();
      final noteInd = item['note_indonesian']?.toString();
      final kaifiyahPegon = item['kaifiyah_pegon']?.toString();
      final kaifiyahInd = item['kaifiyah_indonesian']?.toString();

      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QuranNumberBadge(
                    number: ijazahNum,
                    size: 36,
                    accentColor: AppTheme.emerald800,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (sanad.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.emerald50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  sanad,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.emerald800,
                                  ),
                                ),
                              ),
                            if (pageRange.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.slate100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Hal. $pageRange',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.slate600,
                                  ),
                                ),
                              ),
                            if (repeat != null && repeat > 1)
                              _repeatChip('$repeat×'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if ((notePegon != null && notePegon.isNotEmpty) ||
                  (noteInd != null && noteInd.isNotEmpty)) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.rose500.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: AppTheme.rose500.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_showPegon &&
                          notePegon != null &&
                          notePegon.isNotEmpty) ...[
                        _rtlArabicText(
                          notePegon,
                          style: _pegonStyle.copyWith(color: AppTheme.rose500),
                        ),
                        if (noteInd != null && noteInd.isNotEmpty)
                          const SizedBox(height: 4),
                      ],
                      if (noteInd != null && noteInd.isNotEmpty)
                        Text(
                          'Perhatian: $noteInd',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.rose500,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _rtlArabicText(arabic),
                if (fatihahText != null && fatihahText.isNotEmpty) ...[
                const SizedBox(height: 10),
                Material(
                  color: AppTheme.slate50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                    side: const BorderSide(color: AppTheme.slate200),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    title: const Text(
                      'Teks Lengkap Surat Al-Fatihah',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.emerald800,
                      ),
                    ),
                    children: [_rtlArabicText(fatihahText)],
                  ),
                ),
              ],
              if ((kaifiyahPegon != null && kaifiyahPegon.isNotEmpty) ||
                  (kaifiyahInd != null && kaifiyahInd.isNotEmpty)) ...[
                const SizedBox(height: 12),
                _buildPegonIndBox(
                  pegon: kaifiyahPegon,
                  indonesian: kaifiyahInd,
                  amber: true,
                ),
              ],
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  List<Widget> _buildArticleBody(SirrunNajahSection sec) {
    final widgets = <Widget>[];
    final raw = sec.raw;

    // 1. Pengantar Ayatul Hirzi (khasiyat + points)
    final khasiyatAr = raw['khasiyat_arabic']?.toString();
    final khasiyatTr = raw['khasiyat_translation']?.toString();
    if (khasiyatAr != null && khasiyatAr.isNotEmpty) {
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Khasiyat & Tujuan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.emerald800,
                ),
              ),
              const SizedBox(height: 10),
              _rtlArabicText(khasiyatAr),
              if (_showTranslation &&
                  khasiyatTr != null &&
                  khasiyatTr.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  khasiyatTr,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppTheme.slate600,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // 2. Pengantar Hizbuz Zain fields
    final compilerAr = raw['compiler_arabic']?.toString();
    final ijazahToAr = raw['ijazah_to_arabic']?.toString();
    final verseQuote = raw['verse_quote'] is Map
        ? Map<String, dynamic>.from(raw['verse_quote'] as Map)
        : null;
    final targetLevel = raw['target_level']?.toString();
    final faidahInd = raw['faidah_indonesian']?.toString();

    if (compilerAr != null ||
        ijazahToAr != null ||
        verseQuote != null ||
        faidahInd != null) {
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (targetLevel != null && targetLevel.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _repeatChip(targetLevel),
                  ),
                ),
              if (compilerAr != null && compilerAr.isNotEmpty) ...[
                const Text(
                  'Penyusun Kitab:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.slate500,
                  ),
                ),
                const SizedBox(height: 4),
                _rtlArabicText(compilerAr),
                const SizedBox(height: 10),
              ],
              if (ijazahToAr != null && ijazahToAr.isNotEmpty) ...[
                const Text(
                  'Sanad Ijazah Kepada:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.slate500,
                  ),
                ),
                const SizedBox(height: 4),
                _rtlArabicText(ijazahToAr),
                const SizedBox(height: 10),
              ],
              if (verseQuote != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald50,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: AppTheme.emerald100),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _rtlArabicText(
                        (verseQuote['arabic'] ?? '').toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (verseQuote['reference'] ?? '').toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.emerald800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (faidahInd != null && faidahInd.isNotEmpty)
                Text(
                  faidahInd,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppTheme.slate700,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // 3. Arabic colophon / direct arabic + summary (ijazah-hirzi, khatimatul-khatimah)
    final arabicColophon = raw['arabic_colophon']?.toString();
    final directArabic = raw['arabic']?.toString();
    final summary = raw['summary']?.toString();
    if ((arabicColophon != null && arabicColophon.isNotEmpty) ||
        (directArabic != null && directArabic.isNotEmpty) ||
        (summary != null && summary.isNotEmpty)) {
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.slate200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (arabicColophon != null && arabicColophon.isNotEmpty) ...[
                _rtlArabicText(arabicColophon),
                const SizedBox(height: 10),
              ],
              if (directArabic != null && directArabic.isNotEmpty) ...[
                _rtlArabicText(directArabic),
                const SizedBox(height: 10),
              ],
              if (summary != null && summary.isNotEmpty)
                Text(
                  summary,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppTheme.slate700,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // 4. Top-level string points
    final points = raw['points'] as List?;
    if (points != null) {
      for (var i = 0; i < points.length; i++) {
        widgets.add(
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.slate200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QuranNumberBadge(
                  number: i + 1,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    points[i].toString(),
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: AppTheme.slate700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    // 5. Top-level items (khatimah, hikmah-santri)
    final items = raw['items'] as List?;
    if (items != null) {
      for (final rawItem in items) {
        if (rawItem is! Map) continue;
        final item = Map<String, dynamic>.from(rawItem);
        final itemNum = (item['number'] as num?)?.toInt();
        final title = (item['title'] ?? '').toString();
        final arabic = item['arabic']?.toString();
        final attrAr = item['attribution_arabic']?.toString();
        final textBody =
            (item['translation'] ?? item['indonesian'] ?? '').toString();
        final surahRef = item['surah_reference'] is Map
            ? Map<String, dynamic>.from(item['surah_reference'] as Map)
            : null;

        widgets.add(
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.slate200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title.isNotEmpty)
                  Text(
                    itemNum != null ? '$itemNum. $title' : title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.emerald800,
                    ),
                  ),
                if (attrAr != null && attrAr.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _rtlArabicText(
                    attrAr,
                    style: _pegonStyle.copyWith(color: AppTheme.emerald700),
                  ),
                ],
                if (arabic != null && arabic.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _rtlArabicText(arabic),
                ],
                if (textBody.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    textBody,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: AppTheme.slate700,
                    ),
                  ),
                ],
                if (surahRef != null) ...[
                  const SizedBox(height: 10),
                  Material(
                    color: AppTheme.slate50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                      side: const BorderSide(color: AppTheme.slate200),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      title: Text(
                        'Bacaan ${surahRef['title'] ?? 'Surat'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.emerald800,
                        ),
                      ),
                      children: [
                        for (final a in (surahRef['ayahs'] as List? ?? []))
                          if (a is Map)
                            _buildAyahCard(Map<String, dynamic>.from(a)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }
    }

    // 6. Subsections (keterangan-dan-fadhilah-yasin, adab-dan-syarat-doa)
    final subsections = raw['subsections'] as List?;
    if (subsections != null) {
      for (final rawSub in subsections) {
        if (rawSub is! Map) continue;
        final sub = Map<String, dynamic>.from(rawSub);
        widgets.add(_buildSubsectionBlock(sub));
      }
    }

    return widgets;
  }

  Widget _buildSubsectionBlock(Map<String, dynamic> sub) {
    final title = (sub['title'] ?? '').toString();
    final summary = sub['summary']?.toString();
    final items = sub['items'] as List?;
    final points = sub['points'] as List?;
    final arabicQuotes = sub['arabic_quotes'] as List?;
    final verses = sub['verses'] as List?;
    final quranPrayers = sub['quran_prayers'] as List?;
    final closingPegon = sub['closing_pegon']?.toString();
    final closingInd = sub['closing_indonesian']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty) ...[
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.emerald800,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (summary != null && summary.isNotEmpty) ...[
            Text(
              summary,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: AppTheme.slate700,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (arabicQuotes != null)
            for (final q in arabicQuotes)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.emerald50,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: AppTheme.emerald100),
                ),
                child: _rtlArabicText(q.toString()),
              ),
          if (verses != null)
            for (final v in verses)
              if (v is Map) _buildAyahCard(Map<String, dynamic>.from(v)),
          if (items != null)
            for (var i = 0; i < items.length; i++)
              _buildSubsectionItem(items[i], i + 1),
          if (points != null)
            for (final rawP in points)
              if (rawP is Map)
                _buildFadhilahPoint(Map<String, dynamic>.from(rawP)),
          if (quranPrayers != null) ...[
            const SizedBox(height: 8),
            const Text(
              'Doa-doa Pilihan Al-Qur\'an',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.slate800,
              ),
            ),
            const SizedBox(height: 8),
            for (final qp in quranPrayers)
              if (qp is Map) _buildAyahCard(Map<String, dynamic>.from(qp)),
          ],
          if ((closingPegon != null && closingPegon.isNotEmpty) ||
              (closingInd != null && closingInd.isNotEmpty)) ...[
            const SizedBox(height: 8),
            _buildPegonIndBox(pegon: closingPegon, indonesian: closingInd),
          ],
        ],
      ),
    );
  }

  Widget _buildSubsectionItem(dynamic rawItem, int fallbackNumber) {
    if (rawItem is String) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            QuranNumberBadge(
              number: fallbackNumber,
              size: 30,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                rawItem,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: AppTheme.slate700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (rawItem is Map) {
      final m = Map<String, dynamic>.from(rawItem);
      final subItemNum = (m['number'] as num?)?.toInt() ?? fallbackNumber;
      final title = (m['title'] ?? '').toString();
      final arabic = m['arabic']?.toString();
      final detail = (m['detail'] ?? '').toString();
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.slate50,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: AppTheme.slate200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$subItemNum. $title',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.slate900,
              ),
            ),
            if (arabic != null && arabic.isNotEmpty) ...[
              const SizedBox(height: 8),
              _rtlArabicText(arabic),
            ],
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                detail,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppTheme.slate600,
                ),
              ),
            ],
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildFadhilahPoint(Map<String, dynamic> p) {
    final code = (p['code'] ?? '').toString();
    final title = (p['title'] ?? '').toString();
    final arabicQuote = p['arabic_quote']?.toString();
    final summary = (p['summary'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.slate50,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (code.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: QuranNumberBadge(
                    text: code,
                    size: 32,
                  ),
                ),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.slate900,
                  ),
                ),
              ),
            ],
          ),
          if (arabicQuote != null && arabicQuote.isNotEmpty) ...[
            const SizedBox(height: 8),
            _rtlArabicText(arabicQuote),
          ],
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              summary,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: AppTheme.slate700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _repeatChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.emerald700,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}
