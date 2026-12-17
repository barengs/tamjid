import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class ParentPrayerHadith {
  final String arabic;
  final String translation;
  final String source;

  const ParentPrayerHadith({
    required this.arabic,
    required this.translation,
    required this.source,
  });

  factory ParentPrayerHadith.fromJson(Map<String, dynamic> json) {
    return ParentPrayerHadith(
      arabic: (json['arabic'] ?? '').toString(),
      translation: (json['translation'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
    );
  }
}

class ParentPrayersMetadata {
  final String id;
  final String title;
  final String arabicTitle;
  final String subtitle;
  final ParentPrayerHadith hadithBanner;

  const ParentPrayersMetadata({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.subtitle,
    required this.hadithBanner,
  });

  factory ParentPrayersMetadata.fromJson(Map<String, dynamic> json) {
    return ParentPrayersMetadata(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Doa Orang Tua untuk Anak').toString(),
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      hadithBanner: ParentPrayerHadith.fromJson(
        Map<String, dynamic>.from((json['hadith_banner'] as Map?) ?? {}),
      ),
    );
  }
}

class ParentPrayerItem {
  final String id;
  final int number;
  final String title;
  final String arabic;
  final String latin;
  final String translation;
  final String source;
  final String recommendedTime;
  final String? usageNote;
  final String categoryId;
  final String categoryTitle;

  const ParentPrayerItem({
    required this.id,
    required this.number,
    required this.title,
    required this.arabic,
    required this.latin,
    required this.translation,
    required this.source,
    required this.recommendedTime,
    this.usageNote,
    required this.categoryId,
    required this.categoryTitle,
  });

  factory ParentPrayerItem.fromJson(
    Map<String, dynamic> json, {
    required String categoryId,
    required String categoryTitle,
  }) {
    return ParentPrayerItem(
      id: (json['id'] ?? '').toString(),
      number: (json['number'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      arabic: (json['arabic'] ?? '').toString(),
      latin: (json['latin'] ?? '').toString(),
      translation: (json['translation'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      recommendedTime: (json['recommended_time'] ?? '').toString(),
      usageNote: json['usage_note']?.toString(),
      categoryId: categoryId,
      categoryTitle: categoryTitle,
    );
  }
}

class ParentPrayerCategory {
  final String id;
  final int number;
  final String title;
  final String arabicTitle;
  final String description;
  final List<ParentPrayerItem> prayers;

  const ParentPrayerCategory({
    required this.id,
    required this.number,
    required this.title,
    required this.arabicTitle,
    required this.description,
    required this.prayers,
  });

  factory ParentPrayerCategory.fromJson(Map<String, dynamic> json) {
    final catId = (json['id'] ?? '').toString();
    final catTitle = (json['title'] ?? '').toString();
    final prayersList = (json['prayers'] as List? ?? [])
        .map(
          (e) => ParentPrayerItem.fromJson(
            Map<String, dynamic>.from(e as Map),
            categoryId: catId,
            categoryTitle: catTitle,
          ),
        )
        .toList();

    return ParentPrayerCategory(
      id: catId,
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: catTitle,
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      prayers: prayersList,
    );
  }
}

class ParentPrayerTip {
  final int number;
  final String title;
  final String description;

  const ParentPrayerTip({
    required this.number,
    required this.title,
    required this.description,
  });

  factory ParentPrayerTip.fromJson(Map<String, dynamic> json) {
    return ParentPrayerTip(
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}

class ParentPrayersDocument {
  final ParentPrayersMetadata metadata;
  final List<ParentPrayerCategory> categories;
  final List<ParentPrayerTip> tips;
  final List<ParentPrayerItem> allPrayers;

  ParentPrayersDocument({
    required this.metadata,
    required this.categories,
    required this.tips,
  }) : allPrayers = categories.expand((c) => c.prayers).toList();

  int get totalPrayers => allPrayers.length;

  factory ParentPrayersDocument.fromJson(Map<String, dynamic> json) {
    final metadata = ParentPrayersMetadata.fromJson(
      Map<String, dynamic>.from((json['metadata'] as Map?) ?? {}),
    );
    final categories = (json['categories'] as List? ?? [])
        .map(
          (e) => ParentPrayerCategory.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
    final tips = (json['tips'] as List? ?? [])
        .map(
          (e) => ParentPrayerTip.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();

    return ParentPrayersDocument(
      metadata: metadata,
      categories: categories,
      tips: tips,
    );
  }
}

class ParentPrayersRepository {
  static const String assetPath = 'assets/data/doa_orang_tua_untuk_anak.json';
  static ParentPrayersDocument? _cached;

  static Future<ParentPrayersDocument> load({bool forceReload = false}) async {
    if (!forceReload && _cached != null) {
      return _cached!;
    }
    final jsonString = await rootBundle.loadString(assetPath);
    final map = jsonDecode(jsonString) as Map<String, dynamic>;
    _cached = ParentPrayersDocument.fromJson(map);
    return _cached!;
  }

  static void clearCache() {
    _cached = null;
  }
}
