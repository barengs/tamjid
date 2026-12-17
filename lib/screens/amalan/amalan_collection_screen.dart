import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/amalan_collection_model.dart';
import '../../widgets/quran_number_badge.dart';

class AmalanCollectionScreen extends StatefulWidget {
  final String assetPath;
  final String screenTitle;
  final String prefPrefix;

  const AmalanCollectionScreen({
    super.key,
    required this.assetPath,
    required this.screenTitle,
    required this.prefPrefix,
  });

  @override
  State<AmalanCollectionScreen> createState() => _AmalanCollectionScreenState();
}

class _AmalanCollectionScreenState extends State<AmalanCollectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final Future<AmalanCollectionDocument> _docFuture;

  String _searchQuery = '';
  String _selectedFilter = 'all'; // 'all', 'favorites', or categoryId
  Set<String> _favoriteIds = {};
  double _arabicFontSize = 25.0;
  bool _showLatin = true;
  bool _showTranslation = true;

  final Map<String, int> _dzikirCounts = {};
  final Map<String, int> _selectedTargetOptions = {};

  String get _prefFavorites => '${widget.prefPrefix}_favorites';
  String get _prefArabicSize => '${widget.prefPrefix}_arabic_size';
  String get _prefShowLatin => '${widget.prefPrefix}_show_latin';
  String get _prefShowTranslation => '${widget.prefPrefix}_show_translation';

  @override
  void initState() {
    super.initState();
    _docFuture = AmalanCollectionRepository.load(widget.assetPath);
    _loadPreferences();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final favList = prefs.getStringList(_prefFavorites) ?? [];
      setState(() {
        _favoriteIds = favList.toSet();
        _arabicFontSize =
            (prefs.getDouble(_prefArabicSize) ?? 25.0).clamp(20.0, 36.0);
        _showLatin = prefs.getBool(_prefShowLatin) ?? true;
        _showTranslation = prefs.getBool(_prefShowTranslation) ?? true;
      });
    } catch (_) {}
  }

  Future<void> _saveDisplayPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefArabicSize, _arabicFontSize);
      await prefs.setBool(_prefShowLatin, _showLatin);
      await prefs.setBool(_prefShowTranslation, _showTranslation);
    } catch (_) {}
  }

  Future<void> _toggleShowLatin() async {
    setState(() => _showLatin = !_showLatin);
    await _saveDisplayPrefs();
  }

  Future<void> _toggleShowTranslation() async {
    setState(() => _showTranslation = !_showTranslation);
    await _saveDisplayPrefs();
  }

  Future<void> _toggleFavorite(String itemId) async {
    setState(() {
      if (_favoriteIds.contains(itemId)) {
        _favoriteIds.remove(itemId);
      } else {
        _favoriteIds.add(itemId);
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefFavorites, _favoriteIds.toList());
    } catch (_) {}
  }

  Future<void> _copyItem(AmalanItem item) async {
    final buffer = StringBuffer()
      ..writeln(item.title)
      ..writeln()
      ..writeln(item.arabic);
    if (item.latin.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln(item.latin);
    }
    if (item.translation.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Artinya: "${item.translation}"');
    }
    if (item.source.isNotEmpty) {
      buffer.writeln('(${item.source})');
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Bacaan "${item.title}" disalin ke clipboard'),
        backgroundColor: AppTheme.emerald700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  TextStyle get _arabicTextStyle => TextStyle(
        fontFamily: 'AmiriQuran',
        fontSize: _arabicFontSize,
        height: 2.25,
        color: AppTheme.slate900,
        fontWeight: FontWeight.w400,
        wordSpacing: 2.0,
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
        style: style ?? _arabicTextStyle,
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
                    _saveDisplayPrefs();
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
                      style: _arabicTextStyle,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppTheme.emerald600,
                  title: const Text(
                    'Tampilkan Versi Latin',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.slate800,
                    ),
                  ),
                  value: _showLatin,
                  onChanged: (val) {
                    setModalState(() {});
                    setState(() => _showLatin = val);
                    _saveDisplayPrefs();
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppTheme.emerald600,
                  title: const Text(
                    'Tampilkan Terjemahan',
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
                    _saveDisplayPrefs();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showQuickTocSheet(AmalanCollectionDocument doc) {
    showModalBottomSheet<void>(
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
                          'Daftar Isi Bacaan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                          ),
                        ),
                        Text(
                          '${doc.categories.length} Kategori • ${doc.totalItems} Bacaan',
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
                  for (final cat in doc.categories) ...[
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
                            Text(
                              'Bagian ${cat.number}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.emerald800,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.title,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.emerald900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    for (final item in cat.items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                            side: const BorderSide(color: AppTheme.slate200),
                          ),
                          child: ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            leading: QuranNumberBadge(
                              number: item.number,
                              size: 34,
                            ),
                            title: Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.slate900,
                              ),
                            ),
                            subtitle: Text(
                              item.repeat > 1
                                  ? '${item.repeat}× • ${item.source}'
                                  : item.source,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.slate500,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppTheme.slate400,
                              size: 18,
                            ),
                            onTap: () {
                              Navigator.pop(ctx);
                              final idx = doc.allItems.indexWhere(
                                (p) => p.id == item.id,
                              );
                              if (idx >= 0) {
                                _showFocusReaderSheet(doc.allItems, idx);
                              }
                            },
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFocusReaderSheet(List<AmalanItem> list, int initialIndex) {
    if (list.isEmpty) return;
    var activeIndex = initialIndex.clamp(0, list.length - 1);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final item = list[activeIndex];
          final isFav = _favoriteIds.contains(item.id);
          final targetCount = _effectiveTarget(item);
          final currentCount = _dzikirCounts[item.id] ?? 0;

          return DraggableScrollableSheet(
            initialChildSize: 0.84,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            expand: false,
            builder: (_, scrollCtrl) => SafeArea(
              child: Column(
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.emerald50,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'Bacaan ${activeIndex + 1} / ${list.length}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.emerald800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: isFav ? 'Hapus favorit' : 'Simpan favorit',
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFav ? AppTheme.rose500 : AppTheme.slate500,
                          ),
                          onPressed: () async {
                            await _toggleFavorite(item.id);
                            setModalState(() {});
                          },
                        ),
                        IconButton(
                          tooltip: 'Salin bacaan',
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: AppTheme.slate600,
                          ),
                          onPressed: () => _copyItem(item),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppTheme.slate500,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Row(
                      children: [
                        _showHideTogglePill(
                          label: 'Latin',
                          isVisible: _showLatin,
                          onTap: () async {
                            await _toggleShowLatin();
                            setModalState(() {});
                          },
                        ),
                        const SizedBox(width: 8),
                        _showHideTogglePill(
                          label: 'Terjemah',
                          isVisible: _showTranslation,
                          onTap: () async {
                            await _toggleShowTranslation();
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppTheme.slate200),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.all(20),
                      children: [
                        Text(
                          item.categoryTitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.emerald700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.number}. ${item.title}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (item.fromSirrunNajah)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.emerald700,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Sirrun Najah',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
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
                                item.source,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.emerald800,
                                ),
                              ),
                            ),
                            if (targetCount > 1)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.amber500.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Baca $targetCount×',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.slate50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppTheme.slate200),
                          ),
                          child: _rtlArabicText(
                            item.arabic,
                            style: _arabicTextStyle.copyWith(
                              fontSize:
                                  (_arabicFontSize + 2).clamp(22.0, 38.0),
                            ),
                          ),
                        ),
                        if (_showLatin && item.latin.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            item.latin,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontStyle: FontStyle.italic,
                              height: 1.55,
                              color: AppTheme.emerald800,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (_showTranslation &&
                            item.translation.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(height: 1, color: AppTheme.slate200),
                          const SizedBox(height: 12),
                          Text(
                            item.translation,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.6,
                              color: AppTheme.slate700,
                            ),
                          ),
                        ],
                        if (targetCount > 1) ...[
                          const SizedBox(height: 16),
                          _buildCounterBox(
                            item: item,
                            targetCount: targetCount,
                            currentCount: currentCount,
                            onIncrement: () {
                              setState(() =>
                                  _dzikirCounts[item.id] = currentCount + 1);
                              setModalState(() {});
                            },
                            onReset: () {
                              setState(() => _dzikirCounts[item.id] = 0);
                              setModalState(() {});
                            },
                          ),
                        ],
                        if (item.recommendedTime.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _infoBanner(
                            icon: Icons.schedule_rounded,
                            label: 'Waktu Anjuran: ${item.recommendedTime}',
                          ),
                        ],
                        if (item.note != null && item.note!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _infoBanner(
                            icon: Icons.info_outline_rounded,
                            label: item.note!,
                            isAmber: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppTheme.slate200)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: activeIndex > 0
                                ? () => setModalState(() => activeIndex--)
                                : null,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.emerald800,
                              side: BorderSide(
                                color: activeIndex > 0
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
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: activeIndex < list.length - 1
                                ? () => setModalState(() => activeIndex++)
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
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  int _effectiveTarget(AmalanItem item) {
    if (item.repeatOptions.isNotEmpty) {
      return _selectedTargetOptions[item.id] ?? item.repeatOptions.first;
    }
    return item.repeat;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: Text(widget.screenTitle),
        backgroundColor: AppTheme.emerald700,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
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
          FutureBuilder<AmalanCollectionDocument>(
            future: _docFuture,
            builder: (context, snapshot) => IconButton(
              tooltip: 'Daftar Isi',
              icon: const Icon(Icons.toc_rounded),
              onPressed: snapshot.hasData
                  ? () => _showQuickTocSheet(snapshot.data!)
                  : null,
            ),
          ),
          IconButton(
            tooltip: 'Pengaturan Tampilan',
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
      body: FutureBuilder<AmalanCollectionDocument>(
        future: _docFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.emerald600),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppTheme.rose500,
                      size: 44,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat ${widget.screenTitle}.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.slate800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${snapshot.error ?? "Data tidak ditemukan"}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slate500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final doc = snapshot.data!;
          final query = _searchQuery.trim().toLowerCase();

          final filteredItems = doc.allItems.where((item) {
            if (_selectedFilter == 'favorites' &&
                !_favoriteIds.contains(item.id)) {
              return false;
            }
            if (_selectedFilter != 'all' &&
                _selectedFilter != 'favorites' &&
                item.categoryId != _selectedFilter) {
              return false;
            }
            if (query.isEmpty) return true;
            return item.title.toLowerCase().contains(query) ||
                item.latin.toLowerCase().contains(query) ||
                item.translation.toLowerCase().contains(query) ||
                item.source.toLowerCase().contains(query) ||
                item.categoryTitle.toLowerCase().contains(query);
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _buildHeaderBanner(doc),
              const SizedBox(height: 14),
              _buildSearchField(),
              const SizedBox(height: 10),
              _buildFilterChips(doc),
              const SizedBox(height: 12),
              _buildQuickShowHideBar(),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: AppTheme.emerald800,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Daftar Bacaan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.slate900,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filteredItems.length} Bacaan',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emerald700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (filteredItems.isEmpty)
                _buildEmptyState()
              else
                ...filteredItems.asMap().entries.map(
                  (entry) => _buildItemCard(
                    entry.value,
                    filteredItems,
                    entry.key,
                  ),
                ),
              if (doc.tips.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildTipsSection(doc.tips),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeaderBanner(AmalanCollectionDocument doc) {
    final meta = doc.metadata;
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
            color: AppTheme.emerald800.withValues(alpha: 0.22),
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '${doc.categories.length} Kategori • ${doc.totalItems} Bacaan',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              if (doc.hasSirrunNajahSource)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'Sumber Sirrun Najah',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          if (meta.arabicTitle.isNotEmpty) ...[
            const SizedBox(height: 12),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                meta.arabicTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 22,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                  height: 1.7,
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            meta.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          if (meta.subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              meta.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.45,
                color: Colors.white70,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (val) => setState(() => _searchQuery = val),
      decoration: InputDecoration(
        hintText: 'Cari judul bacaan, latin, terjemahan, atau sumber...',
        hintStyle: const TextStyle(fontSize: 13, color: AppTheme.slate400),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppTheme.slate500,
          size: 20,
        ),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  Icons.clear_rounded,
                  color: AppTheme.slate400,
                  size: 18,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppTheme.slate200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppTheme.slate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: AppTheme.emerald600, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildFilterChips(AmalanCollectionDocument doc) {
    final chips = <Widget>[
      _filterChip(label: 'Semua', value: 'all'),
      _filterChip(
        label: 'Favorit (${_favoriteIds.length})',
        value: 'favorites',
      ),
      if (doc.categories.length > 1)
        ...doc.categories.map(
          (c) => _filterChip(
            label: c.title.split('(').first.split(',').first.trim(),
            value: c.id,
          ),
        ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: chips
            .map((c) => Padding(padding: const EdgeInsets.only(right: 8), child: c))
            .toList(),
      ),
    );
  }

  Widget _filterChip({required String label, required String value}) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = value),
      selectedColor: AppTheme.emerald700,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? AppTheme.emerald700 : AppTheme.slate200,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: isSelected ? Colors.white : AppTheme.slate700,
      ),
      showCheckmark: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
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
            label: 'Latin',
            isVisible: _showLatin,
            onTap: _toggleShowLatin,
          ),
          const SizedBox(width: 8),
          _showHideTogglePill(
            label: 'Terjemah',
            isVisible: _showTranslation,
            onTap: _toggleShowTranslation,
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

  Widget _buildEmptyState() {
    final isFavFilter = _selectedFilter == 'favorites';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        children: [
          Icon(
            isFavFilter ? Icons.favorite_border_rounded : Icons.search_off_rounded,
            size: 36,
            color: AppTheme.slate400,
          ),
          const SizedBox(height: 8),
          Text(
            isFavFilter
                ? 'Belum ada bacaan favorit'
                : 'Bacaan tidak ditemukan',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.slate700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isFavFilter
                ? 'Ketuk ikon hati pada bacaan pilihan untuk menyimpannya di daftar favorit.'
                : 'Coba gunakan kata kunci pencarian atau pilih kategori lain.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.slate500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(
    AmalanItem item,
    List<AmalanItem> activeList,
    int listIndex,
  ) {
    final isFav = _favoriteIds.contains(item.id);
    final targetCount = _effectiveTarget(item);
    final currentCount = _dzikirCounts[item.id] ?? 0;

    return Container(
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              QuranNumberBadge(
                number: item.number,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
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
                        if (item.fromSirrunNajah)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.emerald700,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Sirrun Najah',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        if (item.source.isNotEmpty)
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
                              item.source,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.emerald800,
                              ),
                            ),
                          ),
                        if (item.repeatOptions.isNotEmpty)
                          ...item.repeatOptions.map((opt) {
                            final selected = targetCount == opt;
                            return InkWell(
                              onTap: () => setState(
                                () => _selectedTargetOptions[item.id] = opt,
                              ),
                              borderRadius: BorderRadius.circular(4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppTheme.amber500
                                      : AppTheme.slate100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '$opt×',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.slate700,
                                  ),
                                ),
                              ),
                            );
                          })
                        else if (targetCount > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.amber500.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '$targetCount×',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isFav ? 'Hapus dari favorit' : 'Tambah ke favorit',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? AppTheme.rose500 : AppTheme.slate400,
                  size: 20,
                ),
                onPressed: () => _toggleFavorite(item.id),
              ),
              IconButton(
                tooltip: 'Salin bacaan',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.copy_rounded,
                  color: AppTheme.slate500,
                  size: 19,
                ),
                onPressed: () => _copyItem(item),
              ),
              IconButton(
                tooltip: 'Mode fokus baca',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.fullscreen_rounded,
                  color: AppTheme.emerald700,
                  size: 21,
                ),
                onPressed: () => _showFocusReaderSheet(activeList, listIndex),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _rtlArabicText(item.arabic),
          if (_showLatin && item.latin.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              item.latin,
              style: const TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                height: 1.5,
                color: AppTheme.emerald800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_showTranslation && item.translation.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: AppTheme.slate100),
            const SizedBox(height: 8),
            Text(
              item.translation,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: AppTheme.slate600,
              ),
            ),
          ],
          if (targetCount > 1) ...[
            const SizedBox(height: 10),
            _buildCounterBox(
              item: item,
              targetCount: targetCount,
              currentCount: currentCount,
              onIncrement: () => setState(
                () => _dzikirCounts[item.id] = currentCount + 1,
              ),
              onReset: () => setState(() => _dzikirCounts[item.id] = 0),
            ),
          ],
          if (item.recommendedTime.isNotEmpty) ...[
            const SizedBox(height: 10),
            _infoBanner(
              icon: Icons.schedule_rounded,
              label: 'Waktu Anjuran: ${item.recommendedTime}',
            ),
          ],
          if (item.note != null && item.note!.isNotEmpty) ...[
            const SizedBox(height: 6),
            _infoBanner(
              icon: Icons.info_outline_rounded,
              label: item.note!,
              isAmber: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCounterBox({
    required AmalanItem item,
    required int targetCount,
    required int currentCount,
    required VoidCallback onIncrement,
    required VoidCallback onReset,
  }) {
    final completed = currentCount >= targetCount;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: completed ? AppTheme.emerald50 : AppTheme.slate50,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: completed ? AppTheme.emerald400 : AppTheme.slate200,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Hitungan Bacaan: $currentCount / $targetCount',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: completed ? AppTheme.emerald800 : AppTheme.slate700,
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
              onPressed: onReset,
            ),
          ElevatedButton(
            onPressed: onIncrement,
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

  Widget _infoBanner({
    required IconData icon,
    required String label,
    bool isAmber = false,
  }) {
    final bg = isAmber
        ? AppTheme.amber500.withValues(alpha: 0.1)
        : AppTheme.slate50;
    final border = isAmber
        ? AppTheme.amber500.withValues(alpha: 0.35)
        : AppTheme.slate200;
    final fg = isAmber ? const Color(0xFF92400E) : AppTheme.slate600;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipsSection(List<AmalanTip> tips) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: AppTheme.slate200),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.emerald50,
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Icon(
            Icons.lightbulb_outline_rounded,
            color: AppTheme.emerald700,
            size: 20,
          ),
        ),
        title: const Text(
          'Panduan Pengamalan',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppTheme.slate900,
          ),
        ),
        subtitle: Text(
          '${tips.length} adab & catatan penting',
          style: const TextStyle(fontSize: 11.5, color: AppTheme.slate500),
        ),
        children: [
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QuranNumberBadge(
                    number: tip.number,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tip.title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.slate900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tip.description,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: AppTheme.slate600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
