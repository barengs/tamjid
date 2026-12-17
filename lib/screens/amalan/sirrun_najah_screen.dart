import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/sirrun_najah_model.dart';
import '../../widgets/quran_number_badge.dart';
import 'sirrun_najah_reader_screen.dart';

class SirrunNajahScreen extends StatefulWidget {
  const SirrunNajahScreen({super.key});

  @override
  State<SirrunNajahScreen> createState() => _SirrunNajahScreenState();
}

class _SirrunNajahScreenState extends State<SirrunNajahScreen> {
  static const String _prefLastSectionId = 'sirrun_najah_last_section_id';

  final TextEditingController _searchController = TextEditingController();
  late final Future<SirrunNajahDocument> _docFuture;

  String _searchQuery = '';
  int _selectedBookFilter = 0; // 0 = Semua, 1..4 = Kitab 1..4
  String? _lastSectionId;

  @override
  void initState() {
    super.initState();
    _docFuture = SirrunNajahRepository.load();
    _loadLastReadSection();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLastReadSection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _lastSectionId = prefs.getString(_prefLastSectionId);
      });
    } catch (_) {
      // Abaikan jika SharedPreferences tidak tersedia
    }
  }

  Future<void> _openReader(SirrunNajahDocument doc, int globalIndex) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SirrunNajahReaderScreen(
          document: doc,
          initialGlobalIndex: globalIndex,
        ),
      ),
    );
    await _loadLastReadSection();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Sirrun Najah Wa Salamah'),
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
      body: FutureBuilder<SirrunNajahDocument>(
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
                      'Gagal memuat kitab Sirrun Najah Wa Salamah.',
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
          final lastIdx = doc.indexOfSectionId(_lastSectionId);
          final lastEntry =
              lastIdx >= 0 ? doc.flatEntries[lastIdx] : null;

          final query = _searchQuery.trim().toLowerCase();
          final filteredBooks = doc.books.where((b) {
            if (_selectedBookFilter != 0 && b.number != _selectedBookFilter) {
              return false;
            }
            if (query.isEmpty) return true;
            final bookMatches = b.title.toLowerCase().contains(query) ||
                b.arabicTitle.contains(_searchQuery.trim());
            if (bookMatches) return true;
            return b.sections.any(
              (s) =>
                  s.title.toLowerCase().contains(query) ||
                  s.arabicTitle.contains(_searchQuery.trim()) ||
                  s.pageRange.toLowerCase().contains(query),
            );
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _buildCoverBanner(doc),
              if (lastEntry != null) ...[
                const SizedBox(height: 14),
                _buildContinueReadingCard(doc, lastEntry),
              ],
              const SizedBox(height: 16),
              _buildSearchField(),
              const SizedBox(height: 10),
              _buildBookFilterChips(doc),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.toc_rounded,
                    color: AppTheme.emerald800,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Daftar Isi Kitab',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.slate900,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${doc.flatEntries.length} Bagian',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emerald700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (filteredBooks.isEmpty)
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
                        'Bagian tidak ditemukan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.slate700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Coba gunakan kata kunci pencarian atau filter kitab lain.',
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
                ...filteredBooks.map(
                  (book) => _buildBookGroupCard(doc, book, query),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCoverBanner(SirrunNajahDocument doc) {
    final meta = doc.metadata;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.emerald900, AppTheme.emerald700],
        ),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emerald800.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              'سِرُّ النَّجَاحِ وَالسَّلَامَةِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 24,
                fontWeight: FontWeight.w400,
                color: Colors.white,
                height: 1.7,
              ),
            ),
          ),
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
          if (meta.author.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Penyusun: ${meta.author}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
          if (meta.institution.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              meta.institution,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                color: Colors.white70,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${doc.books.length} Kitab • ${doc.flatEntries.length} Bagian • ${meta.totalPages} Halaman',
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

  Widget _buildContinueReadingCard(
    SirrunNajahDocument doc,
    SirrunNajahFlatEntry entry,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: () => _openReader(doc, entry.globalIndex),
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
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.emerald700,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(
                  Icons.bookmark_rounded,
                  color: Colors.white,
                  size: 22,
                ),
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
                    const SizedBox(height: 2),
                    Text(
                      entry.section.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                    Text(
                      'Kitab ${entry.book.number} • Hal. ${entry.section.pageRange}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slate600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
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
        hintText: 'Cari surat, hizib, doa, ijazah, atau halaman...',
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

  Widget _buildBookFilterChips(SirrunNajahDocument doc) {
    final chips = <Widget>[
      _filterChip(label: 'Semua', bookNum: 0),
      ...doc.books.map(
        (b) => _filterChip(label: 'Kitab ${b.number}', bookNum: b.number),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: chips
            .map(
              (c) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: c,
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _filterChip({required String label, required int bookNum}) {
    final isSelected = _selectedBookFilter == bookNum;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedBookFilter = bookNum),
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

  Widget _buildBookGroupCard(
    SirrunNajahDocument doc,
    SirrunNajahBook book,
    String query,
  ) {
    final allBookEntries =
        doc.flatEntries.where((e) => e.book.id == book.id).toList();
    final bookTitleMatched = query.isNotEmpty &&
        (book.title.toLowerCase().contains(query) ||
            book.arabicTitle.contains(_searchQuery.trim()));

    final entries = (query.isEmpty || bookTitleMatched)
        ? allBookEntries
        : allBookEntries
            .where(
              (e) =>
                  e.section.title.toLowerCase().contains(query) ||
                  e.section.arabicTitle.contains(_searchQuery.trim()) ||
                  e.section.pageRange.toLowerCase().contains(query),
            )
            .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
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
                        'Kitab ${book.number}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Hal. ${book.pageRange}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.emerald800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (book.arabicTitle.isNotEmpty) ...[
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      book.arabicTitle,
                      style: const TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.emerald900,
                        height: 1.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  book.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.slate900,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppTheme.slate100),
            _buildSectionTile(doc, entries[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionTile(
    SirrunNajahDocument doc,
    SirrunNajahFlatEntry entry,
  ) {
    final sec = entry.section;
    final isLastRead = sec.id == _lastSectionId;

    return InkWell(
      onTap: () => _openReader(doc, entry.globalIndex),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            QuranNumberBadge(
              number: entry.globalIndex + 1,
              size: 36,
              accentColor: isLastRead ? AppTheme.emerald800 : AppTheme.emerald700,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    sec.title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.slate900,
                    ),
                  ),
                  if (sec.arabicTitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        sec.arabicTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'AmiriQuran',
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.emerald800,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.slate100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Hal. ${sec.pageRange}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.slate600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.emerald50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sec.badgeLabel,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.emerald800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.slate400,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
