import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'qibla_service.dart';

class NearbyMosque {
  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;
  final double distanceMeters;
  final double bearingDeg;

  const NearbyMosque({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    required this.distanceMeters,
    required this.bearingDeg,
  });

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  String get directionLabel => QiblaService.cardinalDirection(bearingDeg);

  String get googleMapsDirectionsUrl =>
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
}

class NearbyMosqueService {
  static const MethodChannel _locationChannel =
      MethodChannel('id.or.tamjid.mobile/location');

  static const List<String> _overpassEndpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  static final Map<String, List<NearbyMosque>> _cache = {};

  @visibleForTesting
  static Future<List<NearbyMosque>> Function(
    double lat,
    double lng,
    int radiusMeters,
  )? debugFetcher;

  static void clearCache() {
    _cache.clear();
  }

  static String googleMapsSearchUrl(double lat, double lng) =>
      'https://www.google.com/maps/search/masjid+terdekat/@$lat,$lng,15z';

  static Future<bool> openExternalUrl(String url) async {
    try {
      final ok = await _locationChannel.invokeMethod<bool>(
        'openExternalUrl',
        {'url': url},
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<NearbyMosque>> fetchNearby({
    required double lat,
    required double lng,
    int radiusMeters = 5000,
    bool forceRefresh = false,
  }) async {
    if (debugFetcher != null) {
      return debugFetcher!(lat, lng, radiusMeters);
    }

    final cacheKey =
        '${lat.toStringAsFixed(3)}_${lng.toStringAsFixed(3)}_$radiusMeters';
    if (!forceRefresh && _cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    final query = '[out:json][timeout:12];'
        '('
        'node["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,$lat,$lng);'
        'way["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,$lat,$lng);'
        ');'
        'out center 30;';

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 12),
      ),
    );

    Object? lastError;
    for (final endpoint in _overpassEndpoints) {
      try {
        final response = await dio.post<dynamic>(
          endpoint,
          data: {'data': query},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            responseType: ResponseType.json,
          ),
        );

        final raw = response.data;
        final Map<String, dynamic> mapData;
        if (raw is Map<String, dynamic>) {
          mapData = raw;
        } else if (raw is Map) {
          mapData = Map<String, dynamic>.from(raw);
        } else if (raw is String) {
          mapData = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        } else {
          continue;
        }

        final mosques = parseOverpassResponse(
          mapData,
          originLat: lat,
          originLng: lng,
        );
        _cache[cacheKey] = mosques;
        return mosques;
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception(
      'Gagal memuat data masjid terdekat ($lastError)',
    );
  }

  static List<NearbyMosque> parseOverpassResponse(
    Map<String, dynamic> data, {
    required double originLat,
    required double originLng,
  }) {
    final elements = (data['elements'] as List?) ?? const [];
    final results = <NearbyMosque>[];

    for (final item in elements) {
      if (item is! Map) continue;
      final el = Map<String, dynamic>.from(item);

      double? elLat = (el['lat'] as num?)?.toDouble();
      double? elLng = (el['lon'] as num?)?.toDouble();
      if ((elLat == null || elLng == null) && el['center'] is Map) {
        final center = Map<String, dynamic>.from(el['center'] as Map);
        elLat = (center['lat'] as num?)?.toDouble();
        elLng = (center['lon'] as num?)?.toDouble();
      }
      if (elLat == null || elLng == null) continue;

      final tags = el['tags'] is Map
          ? Map<String, dynamic>.from(el['tags'] as Map)
          : const <String, dynamic>{};

      final rawName = (tags['name'] ?? tags['official_name'] ?? '')
          .toString()
          .trim();
      final name = rawName.isNotEmpty ? rawName : 'Masjid / Musholla';

      final address = _extractAddress(tags, elLat, elLng);
      final distance = _haversineMeters(originLat, originLng, elLat, elLng);
      final bearing = _calculateBearing(originLat, originLng, elLat, elLng);

      results.add(
        NearbyMosque(
          id: '${el['type'] ?? 'node'}_${el['id'] ?? '${elLat}_$elLng'}',
          name: name,
          address: address,
          lat: elLat,
          lng: elLng,
          distanceMeters: distance,
          bearingDeg: bearing,
        ),
      );
    }

    results.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    if (results.length > 15) {
      return results.sublist(0, 15);
    }
    return results;
  }

  static String _extractAddress(
    Map<String, dynamic> tags,
    double lat,
    double lng,
  ) {
    final full = (tags['addr:full'] ?? '').toString().trim();
    if (full.isNotEmpty) return full;

    final street = (tags['addr:street'] ?? '').toString().trim();
    final houseNum = (tags['addr:housenumber'] ?? '').toString().trim();
    final streetLine = [street, houseNum].where((s) => s.isNotEmpty).join(' ');
    final area =
        (tags['addr:village'] ?? tags['addr:suburb'] ?? '').toString().trim();
    final city =
        (tags['addr:city'] ?? tags['addr:county'] ?? '').toString().trim();

    final parts = [streetLine, area, city]
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
  }

  static double _haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusM = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusM * c;
  }

  static double _calculateBearing(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final phi1 = lat1 * math.pi / 180.0;
    final phi2 = lat2 * math.pi / 180.0;
    final dLambda = (lng2 - lng1) * math.pi / 180.0;
    final y = math.sin(dLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
    final deg = math.atan2(y, x) * 180.0 / math.pi;
    return (deg + 360.0) % 360.0;
  }
}
