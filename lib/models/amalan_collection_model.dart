import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class AmalanCollectionMetadata {
  final String id;
  final String title;
  final String arabicTitle;
  final String subtitle;
  final String sirrunNajahNote;

  const AmalanCollectionMetadata({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.subtitle,
    required this.sirrunNajahNote,
  });

  factory AmalanCollectionMetadata.fromJson(Map<String, dynamic> json) {
    return AmalanCollectionMetadata(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      sirrunNajahNote: (json['sirrun_najah_note'] ?? '').toString(),
    );
  }
}

class AmalanItem {
  final String id;
  final int number;
  final String title;
  final String arabic;
  final String latin;
  final String translation;
  final String source;
  final int repeat;
  final List<int> repeatOptions;
  final String recommendedTime;
  final String? note;
  final bool fromSirrunNajah;
  final String categoryId;
  final String categoryTitle;

  const AmalanItem({
    required this.id,
    required this.number,
    required this.title,
    required this.arabic,
    required this.latin,
    required this.translation,
    required this.source,
    required this.repeat,
    required this.repeatOptions,
    required this.recommendedTime,
    this.note,
    required this.fromSirrunNajah,
    required this.categoryId,
    required this.categoryTitle,
  });

  factory AmalanItem.fromJson(
    Map<String, dynamic> json, {
    required String categoryId,
    required String categoryTitle,
  }) {
    final opts = (json['repeat_options'] as List? ?? [])
        .map((e) => (e as num).toInt())
        .toList();

    return AmalanItem(
      id: (json['id'] ?? '').toString(),
      number: (json['number'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '').toString(),
      arabic: (json['arabic'] ?? '').toString(),
      latin: (json['latin'] ?? '').toString(),
      translation: (json['translation'] ?? '').toString(),
      source: (json['source'] ?? '').toString(),
      repeat: (json['repeat'] as num?)?.toInt() ?? 1,
      repeatOptions: opts,
      recommendedTime: (json['recommended_time'] ?? '').toString(),
      note: json['note']?.toString(),
      fromSirrunNajah: json['from_sirrun_najah'] == true,
      categoryId: categoryId,
      categoryTitle: categoryTitle,
    );
  }
}

class AmalanCategory {
  final String id;
  final int number;
  final String title;
  final String arabicTitle;
  final String description;
  final List<AmalanItem> items;

  const AmalanCategory({
    required this.id,
    required this.number,
    required this.title,
    required this.arabicTitle,
    required this.description,
    required this.items,
  });

  factory AmalanCategory.fromJson(Map<String, dynamic> json) {
    final catId = (json['id'] ?? '').toString();
    final catTitle = (json['title'] ?? '').toString();
    final itemsList = (json['items'] as List? ?? [])
        .map(
          (e) => AmalanItem.fromJson(
            Map<String, dynamic>.from(e as Map),
            categoryId: catId,
            categoryTitle: catTitle,
          ),
        )
        .toList();

    return AmalanCategory(
      id: catId,
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: catTitle,
      arabicTitle: (json['arabic_title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      items: itemsList,
    );
  }
}

class AmalanTip {
  final int number;
  final String title;
  final String description;

  const AmalanTip({
    required this.number,
    required this.title,
    required this.description,
  });

  factory AmalanTip.fromJson(Map<String, dynamic> json) {
    return AmalanTip(
      number: (json['number'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}

class AmalanCollectionDocument {
  final AmalanCollectionMetadata metadata;
  final List<AmalanCategory> categories;
  final List<AmalanTip> tips;
  final List<AmalanItem> allItems;

  AmalanCollectionDocument({
    required this.metadata,
    required this.categories,
    required this.tips,
  }) : allItems = categories.expand((c) => c.items).toList();

  int get totalItems => allItems.length;

  bool get hasSirrunNajahSource =>
      allItems.any((item) => item.fromSirrunNajah) ||
      metadata.sirrunNajahNote.isNotEmpty;

  factory AmalanCollectionDocument.fromJson(Map<String, dynamic> json) {
    final metadata = AmalanCollectionMetadata.fromJson(
      Map<String, dynamic>.from((json['metadata'] as Map?) ?? {}),
    );
    final categories = (json['categories'] as List? ?? [])
        .map(
          (e) => AmalanCategory.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
    final tips = (json['tips'] as List? ?? [])
        .map(
          (e) => AmalanTip.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();

    return AmalanCollectionDocument(
      metadata: metadata,
      categories: categories,
      tips: tips,
    );
  }
}

class AmalanCollectionRepository {
  static final Map<String, AmalanCollectionDocument> _cache = {};

  static Future<AmalanCollectionDocument> load(
    String assetPath, {
    bool forceReload = false,
  }) async {
    if (!forceReload && _cache.containsKey(assetPath)) {
      return _cache[assetPath]!;
    }
    final jsonString = await rootBundle.loadString(assetPath);
    final map = jsonDecode(jsonString) as Map<String, dynamic>;
    final doc = AmalanCollectionDocument.fromJson(map);
    _cache[assetPath] = doc;
    return doc;
  }

  static void clearCache() {
    _cache.clear();
  }
}
