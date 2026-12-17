import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/majmu_model.dart';
import '../../widgets/quran_number_badge.dart';
import 'majmu_reader_screen.dart';

class MajmuScreen extends StatefulWidget {
  const MajmuScreen({super.key});

  @override
  State<MajmuScreen> createState() => _MajmuScreenState();
}

class _MajmuScreenState extends State<MajmuScreen> {
  static const String _prefLastSurahNum = 'majmu_last_surah_number';

  final TextEditingController _searchController = TextEditingController();
  late final Future<MajmuDocument> _docFuture;

  String _searchQuery = '';
  String _selectedCategoryFilter = 'all'; // 'all', 'surah-majmu', 'juz-30'
  int? _lastSurahNumber;

  @override
  void initState() {
    super.initState();
    _docFuture = MajmuRepository.load();
    _loadLastSurah();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLastSurah() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _lastSurahNumber = prefs.getInt(_prefLastSurahNum);
      });
    } catch (_) {}
  }

  Future<void> _openReader(MajmuDocument doc, int index) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => MajmuReaderScreen(
          document: doc,
          initialIndex: index,
        ),
      ),
    );
    await _loadLastSurah();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Majmu\' & Juz 30'),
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
      body: FutureBuilder<MajmuDocument>(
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
                    const Text(
                      'Gagal memuat data Majmu\' & Juz 30.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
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
          final lastIdx = doc.indexOfSurahNumber(_lastSurahNumber);
          final lastSurah = lastIdx >= 0 ? doc.allSurahs[lastIdx] : null;
          final query = _searchQuery.trim().toLowerCase();

          final filteredCategories = doc.categories.where((c) {
            if (_selectedCategoryFilter != 'all' &&
                c.id != _selectedCategoryFilter) {
              return false;
            }
            if (query.isEmpty) return true;
            return c.surahs.any((s) => _matchesQuery(s, query));
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _buildHeaderBanner(doc),
              if (lastSurah != null) ...[
                const SizedBox(height: 14),
                _buildContinueCard(doc, lastSurah, lastIdx),
              ],
              const SizedBox(height: 14),
              _buildSearchField(),
              const SizedBox(height: 10),
              _buildFilterChips(doc),
              const SizedBox(height: 14),
              if (filteredCategories.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.slate200),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 36,
                        color: AppTheme.slate400,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Surah tidak ditemukan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.slate700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Coba gunakan nama surah, arti, atau nomor surah yang lain.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.slate500,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...filteredCategories.map(
                  (cat) => _buildCategorySection(doc, cat, query),
                ),
            ],
          );
        },
      ),
    );
  }

  bool _matchesQuery(MajmuSurah s, String query) {
    return s.name.toLowerCase().contains(query) ||
        s.meaning.toLowerCase().contains(query) ||
        s.arabicName.contains(_searchQuery.trim()) ||
        s.surahNumber.toString() == query;
  }

  Widget _buildHeaderBanner(MajmuDocument doc) {
    final majmuCount = doc.categories.isNotEmpty
        ? doc.categories[0].surahs.length
        : 11;
    final juz30Count = doc.categories.length > 1
        ? doc.categories[1].surahs.length
        : 37;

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
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              doc.metadata.arabicTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'ArefRuqaa',
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Color(0xFFFEF9C3),
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            doc.metadata.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            doc.metadata.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '$majmuCount Surah Majmu\' • $juz30Count Surah Juz 30',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContinueCard(
    MajmuDocument doc,
    MajmuSurah surah,
    int globalIdx,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: () => _openReader(doc, globalIdx),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.emerald400, width: 1.2),
            color: AppTheme.emerald50.withValues(alpha: 0.55),
          ),
          child: Row(
            children: [
              QuranNumberBadge(
                number: surah.surahNumber,
                size: 38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lanjutkan Membaca',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.emerald700,
                      ),
                    ),
                    Text(
                      surah.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                    Text(
                      '${surah.meaning} • ${surah.totalAyahs} Ayat',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slate600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.emerald700,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Text(
                  'Buka',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (val) => setState(() => _searchQuery = val),
      decoration: InputDecoration(
        hintText: 'Cari nama surah, arti, atau nomor surah...',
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
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: AppTheme.slate200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: AppTheme.slate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: AppTheme.emerald600, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildFilterChips(MajmuDocument doc) {
    final majmuCount = doc.categories.isNotEmpty
        ? doc.categories[0].surahs.length
        : 11;
    final juz30Count = doc.categories.length > 1
        ? doc.categories[1].surahs.length
        : 37;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _filterChip(
              label: 'Semua (${doc.totalSurahs})',
              value: 'all',
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _filterChip(
              label: 'Surah Majmu\' ($majmuCount)',
              value: 'surah-majmu',
            ),
          ),
          _filterChip(
            label: 'Juz 30 ($juz30Count)',
            value: 'juz-30',
          ),
        ],
      ),
    );
  }

  Widget _filterChip({required String label, required String value}) {
    final isSelected = _selectedCategoryFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedCategoryFilter = value),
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

  Widget _buildCategorySection(
    MajmuDocument doc,
    MajmuCategory cat,
    String query,
  ) {
    final surahs = query.isEmpty
        ? cat.surahs
        : cat.surahs.where((s) => _matchesQuery(s, query)).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppTheme.emerald50,
              borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
              border: Border(bottom: BorderSide(color: AppTheme.emerald100)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        cat.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.slate900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.emerald700,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${surahs.length} Surah',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cat.arabicTitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      cat.arabicTitle,
                      style: const TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.emerald800,
                      ),
                    ),
                  ),
                ],
                if (cat.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    cat.description,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slate600,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          for (var i = 0; i < surahs.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppTheme.slate100),
            _buildSurahRow(doc, surahs[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildSurahRow(MajmuDocument doc, MajmuSurah surah) {
    final globalIdx = doc.allSurahs.indexWhere(
      (s) => s.surahNumber == surah.surahNumber && s.categoryId == surah.categoryId,
    );
    final isLastRead = surah.surahNumber == _lastSurahNumber;

    return InkWell(
      onTap: () {
        if (globalIdx >= 0) {
          _openReader(doc, globalIdx);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            QuranNumberBadge(
              number: surah.surahNumber,
              size: 36,
              accentColor: isLastRead ? AppTheme.emerald800 : AppTheme.emerald700,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.slate900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${surah.meaning} • ${surah.revelationType} • ${surah.totalAyahs} Ayat',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slate500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                surah.arabicName,
                style: const TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.emerald800,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.slate400,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
