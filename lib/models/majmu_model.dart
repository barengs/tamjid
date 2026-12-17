import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class MajmuMetadata {
  final String id;
  final String title;
  final String arabicTitle;
  final String subtitle;
  final String quranSource;

  const MajmuMetadata({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.subtitle,
    required this.quranSource,
  });

  factory MajmuMetadata.fromJson(Map<String, dynamic> json) {
    return MajmuMetadata(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Majmu\' & Juz 30').toString(),
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      quranSource: (json['quran_source'] ?? '').toString(),
    );
  }
}

class MajmuAyah {
  final int ayah;
  final String arabic;
  final String latin;
  final String translation;

  const MajmuAyah({
    required this.ayah,
    required this.arabic,
    required this.latin,
    required this.translation,
  });

  factory MajmuAyah.fromJson(Map<String, dynamic> json) {
    return MajmuAyah(
      ayah: (json['ayah'] as num?)?.toInt() ?? 1,
      arabic: (json['arabic'] ?? '').toString(),
      latin: (json['latin'] ?? '').toString(),
      translation: (json['translation'] ?? '').toString(),
    );
  }
}

class MajmuSurah {
  final int surahNumber;
  final String name;
  final String arabicName;
  final String meaning;
  final String revelationType;
  final int totalAyahs;
  final String? bismillah;
  final String fadhilah;
  final List<MajmuAyah> ayahs;
  final String categoryId;
  final String categoryTitle;

  const MajmuSurah({
    required this.surahNumber,
    required this.name,
    required this.arabicName,
    required this.meaning,
    required this.revelationType,
    required this.totalAyahs,
    this.bismillah,
    required this.fadhilah,
    required this.ayahs,
    required this.categoryId,
    required this.categoryTitle,
  });

  factory MajmuSurah.fromJson(
    Map<String, dynamic> json, {
    required String categoryId,
    required String categoryTitle,
  }) {
    final ayahsList = (json['ayahs'] as List? ?? [])
        .map((e) => MajmuAyah.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return MajmuSurah(
      surahNumber: (json['surah_number'] as num?)?.toInt() ?? 1,
      name: (json['name'] ?? '').toString(),
      arabicName: (json['arabic_name'] ?? '').toString(),
      meaning: (json['meaning'] ?? '').toString(),
      revelationType: (json['revelation_type'] ?? '').toString(),
      totalAyahs: (json['total_ayahs'] as num?)?.toInt() ?? ayahsList.length,
      bismillah: json['bismillah']?.toString(),
      fadhilah: (json['fadhilah'] ?? '').toString(),
      ayahs: ayahsList,
      categoryId: categoryId,
      categoryTitle: categoryTitle,
    );
  }
}

class MajmuCategory {
  final String id;
  final int number;
  final String title;
  final String arabicTitle;
  final String description;
  final List<MajmuSurah> surahs;

  const MajmuCategory({
    required this.id,
    required this.number,
    required this.title,
    required this.arabicTitle,
    required this.description,
    required this.surahs,
  });

  factory MajmuCategory.fromJson(Map<String, dynamic> json) {
    final catId = (json['id'] ?? '').toString();
    final catTitle = (json['title'] ?? '').toString();
    final surahsList = (json['surahs'] as List? ?? [])
        .map(
          (e) => MajmuSurah.fromJson(
            Map<String, dynamic>.from(e as Map),
            categoryId: catId,
            categoryTitle: catTitle,
          ),
        )
        .toList();

    return MajmuCategory(
      id: catId,
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: catTitle,
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      surahs: surahsList,
    );
  }
}

class MajmuDocument {
  final MajmuMetadata metadata;
  final List<MajmuCategory> categories;
  final List<MajmuSurah> allSurahs;

  MajmuDocument({
    required this.metadata,
    required this.categories,
  }) : allSurahs = categories.expand((c) => c.surahs).toList();

  int get totalSurahs => allSurahs.length;

  int indexOfSurahNumber(int? surahNumber) {
    if (surahNumber == null) return -1;
    return allSurahs.indexWhere((s) => s.surahNumber == surahNumber);
  }

  factory MajmuDocument.fromJson(Map<String, dynamic> json) {
    final metadata = MajmuMetadata.fromJson(
      Map<String, dynamic>.from((json['metadata'] as Map?) ?? {}),
    );
    final categories = (json['categories'] as List? ?? [])
        .map(
          (e) => MajmuCategory.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();

    return MajmuDocument(
      metadata: metadata,
      categories: categories,
    );
  }
}

class MajmuRepository {
  static const String assetPath = 'assets/data/majmu_surah.json';
  static MajmuDocument? _cached;

  static Future<MajmuDocument> load({bool forceReload = false}) async {
    if (!forceReload && _cached != null) {
      return _cached!;
    }
    final jsonString = await rootBundle.loadString(assetPath);
    final map = jsonDecode(jsonString) as Map<String, dynamic>;
    _cached = MajmuDocument.fromJson(map);
    return _cached!;
  }

  static void clearCache() {
    _cached = null;
  }
}
