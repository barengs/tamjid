import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'lat': lat,
        'lng': lng,
        'distance_meters': distanceMeters,
        'bearing_deg': bearingDeg,
      };

  factory NearbyMosque.fromJson(Map<String, dynamic> json) {
    return NearbyMosque(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Masjid / Musholla').toString(),
      address: (json['address'] ?? '').toString(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      distanceMeters: (json['distance_meters'] as num).toDouble(),
      bearingDeg: (json['bearing_deg'] as num).toDouble(),
    );
  }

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

  static const String _genericName = 'Masjid / Musholla';
  static const String _diskCachePrefix = 'nearby_mosques_v1_';
  static const Duration _diskCacheTtl = Duration(hours: 6);

  static const List<String> _overpassEndpoints = [
    'https://overpass.private.coffee/api/interpreter',
    'https://maps.vk.com/osm/tools/overpass/api/interpreter',
    'https://overpass-api.de/api/interpreter',
  ];

  static const String _photonEndpoint = 'https://photon.komoot.io/api';
  static const String _nominatimEndpoint =
      'https://nominatim.openstreetmap.org/search';

  static const Map<String, String> _defaultHeaders = {
    'User-Agent': 'E-Panyeppen/1.0 (https://tamjid.or.id)',
    'Accept': 'application/json',
    'Accept-Language': 'id,en;q=0.8',
  };

  static final RegExp _mosqueKeywordRegex = RegExp(
    r'\b(masjid|musholla|mushola|musalla|surau|langgar|mosque)\b',
    caseSensitive: false,
  );

  static final Map<String, List<NearbyMosque>> _cache = {};

  @visibleForTesting
  static Future<List<NearbyMosque>> Function(
    double lat,
    double lng,
    int radiusMeters,
  )? debugFetcher;

  @visibleForTesting
  static Dio? debugDio;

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

  static Dio _createDio({
    Duration connectTimeout = const Duration(seconds: 8),
    Duration receiveTimeout = const Duration(seconds: 12),
  }) {
    if (debugDio != null) {
      return debugDio!;
    }
    return Dio(
      BaseOptions(
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        headers: _defaultHeaders,
      ),
    );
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

    if (!forceRefresh) {
      final cached = await _loadDiskCache(cacheKey, maxAge: _diskCacheTtl);
      if (cached != null && cached.isNotEmpty) {
        _cache[cacheKey] = cached;
        return cached;
      }
    }

    Object? lastError;
    bool anyProviderSucceeded = false;

    // Tier 1: Overpass mirrors
    try {
      final overpassResults = await _fetchFromOverpass(
        lat: lat,
        lng: lng,
        radiusMeters: radiusMeters,
      );
      anyProviderSucceeded = true;
      if (overpassResults.isNotEmpty) {
        _cache[cacheKey] = overpassResults;
        await _saveDiskCache(cacheKey, overpassResults);
        return overpassResults;
      }
    } catch (e) {
      lastError = e;
    }

    // Tier 2: Photon Komoot OSM API
    try {
      final photonResults = await _fetchFromPhoton(
        lat: lat,
        lng: lng,
        radiusMeters: radiusMeters,
      );
      anyProviderSucceeded = true;
      if (photonResults.isNotEmpty) {
        _cache[cacheKey] = photonResults;
        await _saveDiskCache(cacheKey, photonResults);
        return photonResults;
      }
    } catch (e) {
      lastError = e;
    }

    // Tier 3: Nominatim bounded search
    try {
      final nominatimResults = await _fetchFromNominatim(
        lat: lat,
        lng: lng,
        radiusMeters: radiusMeters,
      );
      anyProviderSucceeded = true;
      if (nominatimResults.isNotEmpty) {
        _cache[cacheKey] = nominatimResults;
        await _saveDiskCache(cacheKey, nominatimResults);
        return nominatimResults;
      }
    } catch (e) {
      lastError = e;
    }

    if (anyProviderSucceeded) {
      _cache[cacheKey] = const [];
      return const [];
    }

    // Stale disk cache fallback when all providers fail
    final staleCached = await _loadDiskCache(cacheKey);
    if (staleCached != null && staleCached.isNotEmpty) {
      _cache[cacheKey] = staleCached;
      return staleCached;
    }

    throw Exception(
      'Gagal memuat data masjid terdekat ($lastError)',
    );
  }

  static Future<List<NearbyMosque>> _fetchFromOverpass({
    required double lat,
    required double lng,
    required int radiusMeters,
  }) async {
    final query = '[out:json][timeout:12];'
        '('
        'nwr["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,$lat,$lng);'
        'nwr["building"="mosque"](around:$radiusMeters,$lat,$lng);'
        ');'
        'out center tags 30;';

    final dio = _createDio(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
    );

    Object? lastError;
    for (final endpoint in _overpassEndpoints) {
      try {
        final response = await dio.post<dynamic>(
          endpoint,
          data: {'data': query},
          options: Options(
            headers: _defaultHeaders,
            contentType: Headers.formUrlEncodedContentType,
            responseType: ResponseType.plain,
            validateStatus: (code) => code != null && code >= 200 && code < 500,
          ),
        );

        if (response.statusCode != 200) {
          lastError = 'HTTP ${response.statusCode} from $endpoint';
          continue;
        }

        final decoded = _safeDecodeJson(response.data);
        if (decoded is! Map) {
          lastError = 'Invalid JSON response from $endpoint';
          continue;
        }

        final mapData = Map<String, dynamic>.from(decoded);
        if (mapData['elements'] is! List) {
          lastError = 'Missing elements in response from $endpoint';
          continue;
        }

        return parseOverpassResponse(
          mapData,
          originLat: lat,
          originLng: lng,
        );
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception('Semua mirror Overpass gagal ($lastError)');
  }

  static Future<List<NearbyMosque>> _fetchFromPhoton({
    required double lat,
    required double lng,
    required int radiusMeters,
  }) async {
    final dio = _createDio(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 10),
    );

    final primary = await _queryPhoton(
      dio: dio,
      query: 'masjid',
      lat: lat,
      lng: lng,
      radiusMeters: radiusMeters,
    );

    final combined = <NearbyMosque>[...primary];
    if (combined.length < 5) {
      try {
        final secondary = await _queryPhoton(
          dio: dio,
          query: 'musholla',
          lat: lat,
          lng: lng,
          radiusMeters: radiusMeters,
        );
        combined.addAll(secondary);
      } catch (_) {
        // Primary query succeeded, ignore secondary failure
      }
    }

    return _deduplicateAndSort(combined);
  }

  static Future<List<NearbyMosque>> _queryPhoton({
    required Dio dio,
    required String query,
    required double lat,
    required double lng,
    required int radiusMeters,
  }) async {
    final response = await dio.get<dynamic>(
      _photonEndpoint,
      queryParameters: {
        'q': query,
        'lat': lat,
        'lon': lng,
        'limit': 25,
      },
      options: Options(
        headers: _defaultHeaders,
        responseType: ResponseType.plain,
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 10),
        validateStatus: (code) => code != null && code >= 200 && code < 500,
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Photon HTTP ${response.statusCode}');
    }

    final decoded = _safeDecodeJson(response.data);
    if (decoded is! Map) {
      throw Exception('Photon invalid JSON response');
    }

    return parsePhotonResponse(
      Map<String, dynamic>.from(decoded),
      originLat: lat,
      originLng: lng,
      radiusMeters: radiusMeters,
    );
  }

  static Future<List<NearbyMosque>> _fetchFromNominatim({
    required double lat,
    required double lng,
    required int radiusMeters,
  }) async {
    final dio = _createDio(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 10),
    );

    final dLat = radiusMeters / 111320.0;
    final cosLat = math.max(0.1, math.cos(lat * math.pi / 180.0));
    final dLng = radiusMeters / (111320.0 * cosLat);

    final west = lng - dLng;
    final north = lat + dLat;
    final east = lng + dLng;
    final south = lat - dLat;

    final response = await dio.get<dynamic>(
      _nominatimEndpoint,
      queryParameters: {
        'format': 'jsonv2',
        'q': 'masjid',
        'bounded': '1',
        'viewbox': '$west,$north,$east,$south',
        'limit': '20',
        'addressdetails': '1',
      },
      options: Options(
        headers: _defaultHeaders,
        responseType: ResponseType.plain,
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 10),
        validateStatus: (code) => code != null && code >= 200 && code < 500,
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Nominatim HTTP ${response.statusCode}');
    }

    final decoded = _safeDecodeJson(response.data);
    if (decoded is! List) {
      throw Exception('Nominatim invalid JSON response');
    }

    return parseNominatimResponse(
      decoded,
      originLat: lat,
      originLng: lng,
      radiusMeters: radiusMeters,
    );
  }

  static dynamic _safeDecodeJson(dynamic raw) {
    if (raw is Map || raw is List) return raw;
    if (raw is! String) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty ||
        (!trimmed.startsWith('{') && !trimmed.startsWith('['))) {
      return null;
    }
    try {
      return jsonDecode(trimmed);
    } catch (_) {
      return null;
    }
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
      final name = rawName.isNotEmpty ? rawName : _genericName;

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

    return _deduplicateAndSort(results);
  }

  static List<NearbyMosque> parsePhotonResponse(
    Map<String, dynamic> data, {
    required double originLat,
    required double originLng,
    required int radiusMeters,
  }) {
    final features = (data['features'] as List?) ?? const [];
    final results = <NearbyMosque>[];

    for (final item in features) {
      if (item is! Map) continue;
      final feature = Map<String, dynamic>.from(item);
      final geometry = feature['geometry'];
      if (geometry is! Map) continue;
      final coords = geometry['coordinates'];
      if (coords is! List || coords.length < 2) continue;

      final elLng = (coords[0] as num?)?.toDouble();
      final elLat = (coords[1] as num?)?.toDouble();
      if (elLat == null || elLng == null) continue;

      final props = feature['properties'] is Map
          ? Map<String, dynamic>.from(feature['properties'] as Map)
          : const <String, dynamic>{};

      final osmKey = (props['osm_key'] ?? '').toString().toLowerCase();
      if (osmKey == 'highway' || osmKey == 'boundary' || osmKey == 'route') {
        continue;
      }

      final osmValue = (props['osm_value'] ?? '').toString().toLowerCase();
      final rawName = (props['name'] ?? '').toString().trim();

      final isPlaceOfWorship =
          osmValue == 'place_of_worship' || osmValue == 'mosque';
      final hasMosqueName = _mosqueKeywordRegex.hasMatch(rawName);
      if (!isPlaceOfWorship && !hasMosqueName) continue;

      final distance = _haversineMeters(originLat, originLng, elLat, elLng);
      if (distance > radiusMeters) continue;

      final name = rawName.isNotEmpty ? rawName : _genericName;
      final address = _extractPhotonAddress(props, elLat, elLng);
      final bearing = _calculateBearing(originLat, originLng, elLat, elLng);

      results.add(
        NearbyMosque(
          id: 'photon_${props['osm_type'] ?? 'N'}_${props['osm_id'] ?? '${elLat}_$elLng'}',
          name: name,
          address: address,
          lat: elLat,
          lng: elLng,
          distanceMeters: distance,
          bearingDeg: bearing,
        ),
      );
    }

    return _deduplicateAndSort(results);
  }

  static List<NearbyMosque> parseNominatimResponse(
    List<dynamic> data, {
    required double originLat,
    required double originLng,
    required int radiusMeters,
  }) {
    final results = <NearbyMosque>[];

    for (final item in data) {
      if (item is! Map) continue;
      final el = Map<String, dynamic>.from(item);

      final itemClass = (el['class'] ?? '').toString().toLowerCase();
      if (itemClass == 'highway' || itemClass == 'boundary') {
        continue;
      }

      final elLat = double.tryParse((el['lat'] ?? '').toString());
      final elLng = double.tryParse((el['lon'] ?? '').toString());
      if (elLat == null || elLng == null) continue;

      final distance = _haversineMeters(originLat, originLng, elLat, elLng);
      if (distance > radiusMeters) continue;

      final displayName = (el['display_name'] ?? '').toString().trim();
      final rawName = (el['name'] ?? '').toString().trim();
      final fallbackName =
          displayName.isNotEmpty ? displayName.split(',').first.trim() : '';
      final name = rawName.isNotEmpty
          ? rawName
          : (fallbackName.isNotEmpty ? fallbackName : _genericName);

      final address = _extractNominatimAddress(el, elLat, elLng);
      final bearing = _calculateBearing(originLat, originLng, elLat, elLng);

      results.add(
        NearbyMosque(
          id: 'nominatim_${el['osm_type'] ?? 'n'}_${el['osm_id'] ?? el['place_id'] ?? '${elLat}_$elLng'}',
          name: name,
          address: address,
          lat: elLat,
          lng: elLng,
          distanceMeters: distance,
          bearingDeg: bearing,
        ),
      );
    }

    return _deduplicateAndSort(results);
  }

  static List<NearbyMosque> _deduplicateAndSort(List<NearbyMosque> items) {
    final sorted = List<NearbyMosque>.from(items)
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    final unique = <NearbyMosque>[];
    for (final candidate in sorted) {
      final candidateNorm = _normalizeName(candidate.name);
      final isCandidateGeneric = candidate.name == _genericName;

      var duplicateIndex = -1;
      for (var i = 0; i < unique.length; i++) {
        final existing = unique[i];
        final distBetween = _haversineMeters(
          existing.lat,
          existing.lng,
          candidate.lat,
          candidate.lng,
        );
        if (distBetween < 40) {
          final existingNorm = _normalizeName(existing.name);
          final isExistingGeneric = existing.name == _genericName;
          if (existingNorm == candidateNorm ||
              isExistingGeneric ||
              isCandidateGeneric) {
            duplicateIndex = i;
            break;
          }
        }
      }

      if (duplicateIndex == -1) {
        unique.add(candidate);
      } else if (unique[duplicateIndex].name == _genericName &&
          !isCandidateGeneric) {
        unique[duplicateIndex] = candidate;
      }
    }

    if (unique.length > 15) {
      return unique.sublist(0, 15);
    }
    return unique;
  }

  static String _normalizeName(String name) {
    return name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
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

  static String _extractPhotonAddress(
    Map<String, dynamic> props,
    double lat,
    double lng,
  ) {
    final street = (props['street'] ?? '').toString().trim();
    final houseNum = (props['housenumber'] ?? '').toString().trim();
    final streetLine = [street, houseNum].where((s) => s.isNotEmpty).join(' ');
    final area = (props['district'] ?? props['locality'] ?? '')
        .toString()
        .trim();
    final city = (props['city'] ?? props['county'] ?? props['state'] ?? '')
        .toString()
        .trim();

    final parts = [streetLine, area, city]
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
  }

  static String _extractNominatimAddress(
    Map<String, dynamic> el,
    double lat,
    double lng,
  ) {
    final addr = el['address'];
    if (addr is Map) {
      final road = (addr['road'] ?? '').toString().trim();
      final area = (addr['village'] ??
              addr['suburb'] ??
              addr['neighbourhood'] ??
              addr['hamlet'] ??
              '')
          .toString()
          .trim();
      final city =
          (addr['city'] ?? addr['county'] ?? addr['town'] ?? '').toString().trim();
      final parts = [road, area, city].where((p) => p.isNotEmpty).toList();
      if (parts.isNotEmpty) {
        return parts.join(', ');
      }
    }

    final displayName = (el['display_name'] ?? '').toString().trim();
    if (displayName.isNotEmpty) {
      final parts = displayName
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.length > 1) {
        return parts.skip(1).take(3).join(', ');
      }
      return displayName;
    }

    return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
  }

  static Future<List<NearbyMosque>?> _loadDiskCache(
    String cacheKey, {
    Duration? maxAge,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_diskCachePrefix$cacheKey');
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;

      final savedAtMs = (decoded['saved_at'] as num?)?.toInt();
      if (maxAge != null && savedAtMs != null) {
        final age = DateTime.now().millisecondsSinceEpoch - savedAtMs;
        if (age > maxAge.inMilliseconds) {
          return null;
        }
      }

      final items = decoded['items'];
      if (items is! List) return null;

      return items
          .whereType<Map>()
          .map((e) => NearbyMosque.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveDiskCache(
    String cacheKey,
    List<NearbyMosque> items,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'saved_at': DateTime.now().millisecondsSinceEpoch,
        'items': items.map((e) => e.toJson()).toList(),
      });
      await prefs.setString('$_diskCachePrefix$cacheKey', payload);
    } catch (_) {
      // Ignore cache persistence errors
    }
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
