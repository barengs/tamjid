import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class SirrunNajahMetadata {
  final String id;
  final String title;
  final String arabicTitle;
  final String author;
  final String authorArabic;
  final String institution;
  final String institutionArabic;
  final int totalPages;
  final String quranSource;

  const SirrunNajahMetadata({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.author,
    required this.authorArabic,
    required this.institution,
    required this.institutionArabic,
    required this.totalPages,
    required this.quranSource,
  });

  factory SirrunNajahMetadata.fromJson(Map<String, dynamic> json) {
    return SirrunNajahMetadata(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Sirrun Najah Wa Salamah').toString(),
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      author: (json['author'] ?? '').toString(),
      authorArabic: (json['author_arabic'] ?? '').toString(),
      institution: (json['institution'] ?? '').toString(),
      institutionArabic: (json['institution_arabic'] ?? '').toString(),
      totalPages: (json['total_pages'] as num?)?.toInt() ?? 206,
      quranSource: (json['quran_source'] ?? '').toString(),
    );
  }
}

class SirrunNajahSection {
  final String id;
  final String type;
  final String title;
  final String arabicTitle;
  final String pageRange;
  final String? bismillah;
  final int? repeat;
  final Map<String, dynamic> raw;

  const SirrunNajahSection({
    required this.id,
    required this.type,
    required this.title,
    required this.arabicTitle,
    required this.pageRange,
    this.bismillah,
    this.repeat,
    required this.raw,
  });

  factory SirrunNajahSection.fromJson(Map<String, dynamic> json) {
    return SirrunNajahSection(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'article').toString(),
      title: (json['title'] ?? '').toString(),
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      pageRange: (json['page_range'] ?? '').toString(),
      bismillah: json['bismillah']?.toString(),
      repeat: (json['repeat'] as num?)?.toInt(),
      raw: json,
    );
  }

  String get badgeLabel {
    switch (type) {
      case 'surah':
        final totalAyahs = (raw['total_ayahs'] as num?)?.toInt() ??
            ((raw['ayahs'] as List?)?.length ?? 0);
        if (repeat != null && repeat! > 1) {
          return '$totalAyahs Ayat • $repeat×';
        }
        return '$totalAyahs Ayat';
      case 'verses':
        final groups = raw['groups'] as List?;
        if (groups != null) {
          return '${groups.length} Rangkaian';
        }
        final verses = raw['verses'] as List?;
        if (verses != null) {
          return '${verses.length} Ayat';
        }
        return 'Ayat Pilihan';
      case 'instruction':
        final items = raw['items'] as List?;
        return '${items?.length ?? 0} Poin';
      case 'tawasul':
        final items = raw['items'] as List?;
        if (items != null) {
          return '${items.length} Hadhoroh';
        }
        return 'Pembukaan & Tawasul';
      case 'doa':
        final items = raw['items'] as List?;
        if (items != null && items.length > 1) {
          return '${items.length} Doa';
        }
        return 'Doa';
      case 'hizib':
        return 'Hizib';
      case 'wirid':
        final items = raw['items'] as List?;
        return '${items?.length ?? 0} Dzikir';
      case 'ijazah_list':
        final items = raw['items'] as List?;
        return '${items?.length ?? 0} Ijazah';
      default:
        return 'Keterangan';
    }
  }
}

class SirrunNajahBook {
  final String id;
  final int number;
  final String title;
  final String arabicTitle;
  final String pageRange;
  final List<SirrunNajahSection> sections;

  const SirrunNajahBook({
    required this.id,
    required this.number,
    required this.title,
    required this.arabicTitle,
    required this.pageRange,
    required this.sections,
  });

  factory SirrunNajahBook.fromJson(Map<String, dynamic> json) {
    final sectionsList = (json['sections'] as List? ?? [])
        .map((e) => SirrunNajahSection.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return SirrunNajahBook(
      id: (json['id'] ?? '').toString(),
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      pageRange: (json['page_range'] ?? '').toString(),
      sections: sectionsList,
    );
  }
}

class SirrunNajahFlatEntry {
  final int bookIndex;
  final int sectionIndex;
  final int globalIndex;
  final SirrunNajahBook book;
  final SirrunNajahSection section;

  const SirrunNajahFlatEntry({
    required this.bookIndex,
    required this.sectionIndex,
    required this.globalIndex,
    required this.book,
    required this.section,
  });
}

class SirrunNajahDocument {
  final SirrunNajahMetadata metadata;
  final List<SirrunNajahBook> books;
  final List<SirrunNajahFlatEntry> flatEntries;

  SirrunNajahDocument({
    required this.metadata,
    required this.books,
  }) : flatEntries = _buildFlatEntries(books);

  static List<SirrunNajahFlatEntry> _buildFlatEntries(List<SirrunNajahBook> books) {
    final result = <SirrunNajahFlatEntry>[];
    var globalIdx = 0;
    for (var bIdx = 0; bIdx < books.length; bIdx++) {
      final book = books[bIdx];
      for (var sIdx = 0; sIdx < book.sections.length; sIdx++) {
        result.add(
          SirrunNajahFlatEntry(
            bookIndex: bIdx,
            sectionIndex: sIdx,
            globalIndex: globalIdx++,
            book: book,
            section: book.sections[sIdx],
          ),
        );
      }
    }
    return result;
  }

  int indexOfSectionId(String? sectionId) {
    if (sectionId == null || sectionId.isEmpty) return -1;
    return flatEntries.indexWhere((e) => e.section.id == sectionId);
  }

  factory SirrunNajahDocument.fromJson(Map<String, dynamic> json) {
    final metadata = SirrunNajahMetadata.fromJson(
      Map<String, dynamic>.from((json['metadata'] as Map?) ?? {}),
    );
    final booksList = (json['books'] as List? ?? [])
        .map((e) => SirrunNajahBook.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return SirrunNajahDocument(
      metadata: metadata,
      books: booksList,
    );
  }
}

class SirrunNajahRepository {
  static const String assetPath = 'assets/data/sirrun_najah_wa_salamah.json';
  static SirrunNajahDocument? _cached;

  static Future<SirrunNajahDocument> load({bool forceReload = false}) async {
    if (!forceReload && _cached != null) {
      return _cached!;
    }
    final jsonString = await rootBundle.loadString(assetPath);
    final map = jsonDecode(jsonString) as Map<String, dynamic>;
    _cached = SirrunNajahDocument.fromJson(map);
    return _cached!;
  }

  static void clearCache() {
    _cached = null;
  }
}

String toArabicDigits(int number) {
  const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  final chars = number.toString().split('');
  return chars.map((c) {
    final code = c.codeUnitAt(0) - 48;
    if (code >= 0 && code <= 9) {
      return arabicDigits[code];
    }
    return c;
  }).join();
}
