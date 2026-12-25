import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tamjid/services/nearby_mosque_service.dart';

class _MockAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _MockAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
    },
  );
}

ResponseBody _textResponse(String body, {int statusCode = 429}) {
  return ResponseBody.fromString(
    body,
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['text/html; charset=utf-8'],
    },
  );
}

void main() {
  const originLat = -7.0750;
  const originLng = 113.4333;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NearbyMosqueService.clearCache();
    NearbyMosqueService.debugFetcher = null;
  });

  tearDown(() {
    NearbyMosqueService.debugDio = null;
    NearbyMosqueService.debugFetcher = null;
    NearbyMosqueService.clearCache();
  });

  test('parseOverpassResponse handles node, way center, sorting, and dedupe', () {
    final parsed = NearbyMosqueService.parseOverpassResponse(
      {
        'elements': [
          {
            'type': 'node',
            'id': 1,
            'lat': -7.0800,
            'lon': 113.4333,
            'tags': {
              'name': 'Masjid Jauh',
              'addr:street': 'Jl. Raya Selatan',
            },
          },
          {
            'type': 'way',
            'id': 2,
            'center': {
              'lat': -7.0755,
              'lon': 113.4333,
            },
            'tags': {
              'name': 'Masjid Al-Ikhlas',
              'addr:village': 'Potoan Laok',
            },
          },
          // Duplicate close to Masjid Al-Ikhlas (<40m) with same name
          {
            'type': 'node',
            'id': 3,
            'lat': -7.07555,
            'lon': 113.43332,
            'tags': {
              'name': 'masjid al-ikhlas',
            },
          },
          // Generic duplicate close to Masjid Al-Ikhlas (<40m)
          {
            'type': 'node',
            'id': 4,
            'lat': -7.07552,
            'lon': 113.43331,
            'tags': {},
          },
        ],
      },
      originLat: originLat,
      originLng: originLng,
    );

    expect(parsed.length, 2);
    expect(parsed[0].name, 'Masjid Al-Ikhlas');
    expect(parsed[0].address, 'Potoan Laok');
    expect(parsed[1].name, 'Masjid Jauh');
    expect(parsed[0].distanceMeters, lessThan(parsed[1].distanceMeters));
  });

  test('parsePhotonResponse includes mosques, rejects highways and far items', () {
    final parsed = NearbyMosqueService.parsePhotonResponse(
      {
        'features': [
          {
            'geometry': {
              'type': 'Point',
              'coordinates': [113.4340, -7.0755],
            },
            'properties': {
              'osm_type': 'N',
              'osm_id': 10,
              'osm_key': 'amenity',
              'osm_value': 'place_of_worship',
              'name': 'Masjid Jamik',
              'street': 'Jl. Utama',
              'city': 'Pamekasan',
            },
          },
          {
            'geometry': {
              'type': 'Point',
              'coordinates': [113.4335, -7.0752],
            },
            'properties': {
              'osm_type': 'W',
              'osm_id': 11,
              'osm_key': 'highway',
              'osm_value': 'residential',
              'name': 'Jalan Masjid',
            },
          },
          {
            'geometry': {
              'type': 'Point',
              'coordinates': [113.6000, -7.2000],
            },
            'properties': {
              'osm_type': 'N',
              'osm_id': 12,
              'osm_key': 'amenity',
              'osm_value': 'place_of_worship',
              'name': 'Masjid Sangat Jauh',
            },
          },
        ],
      },
      originLat: originLat,
      originLng: originLng,
      radiusMeters: 5000,
    );

    expect(parsed.length, 1);
    expect(parsed[0].name, 'Masjid Jamik');
    expect(parsed[0].address, 'Jl. Utama, Pamekasan');
  });

  test('parseNominatimResponse includes nearby mosques and rejects highways', () {
    final parsed = NearbyMosqueService.parseNominatimResponse(
      [
        {
          'osm_type': 'way',
          'osm_id': 101,
          'class': 'amenity',
          'lat': '-7.0760',
          'lon': '113.4340',
          'name': 'Masjid Agung',
          'address': {
            'road': 'Jl. Tengah',
            'village': 'Palengaan',
            'county': 'Pamekasan',
          },
        },
        {
          'osm_type': 'way',
          'osm_id': 102,
          'class': 'highway',
          'lat': '-7.0752',
          'lon': '113.4334',
          'name': 'Jalan Masjid Agung',
        },
        {
          'osm_type': 'node',
          'osm_id': 103,
          'class': 'amenity',
          'lat': '-7.3000',
          'lon': '113.4333',
          'name': 'Masjid Luar Radius',
        },
      ],
      originLat: originLat,
      originLng: originLng,
      radiusMeters: 5000,
    );

    expect(parsed.length, 1);
    expect(parsed[0].name, 'Masjid Agung');
    expect(parsed[0].address, 'Jl. Tengah, Palengaan, Pamekasan');
  });

  test('fetchNearby falls back to Photon when Overpass fails and sends User-Agent', () async {
    final calledUrls = <String>[];
    final dio = Dio();
    dio.httpClientAdapter = _MockAdapter((options) async {
      final url = options.uri.toString();
      calledUrls.add(url);
      expect(options.headers['User-Agent'], isNotNull);
      expect(options.headers['User-Agent'].toString(), isNotEmpty);
      expect(url, isNot(contains('overpass.kumi.systems')));

      if (url.contains('overpass')) {
        return _textResponse('<html>429 Too Many Requests</html>', statusCode: 429);
      }
      if (url.contains('photon.komoot.io')) {
        return _jsonResponse({
          'features': [
            {
              'geometry': {
                'type': 'Point',
                'coordinates': [113.4342, -7.0758],
              },
              'properties': {
                'osm_type': 'N',
                'osm_id': 501,
                'osm_key': 'amenity',
                'osm_value': 'place_of_worship',
                'name': 'Masjid Photon',
                'city': 'Pamekasan',
              },
            },
          ],
        });
      }
      return _textResponse('unexpected', statusCode: 500);
    });
    NearbyMosqueService.debugDio = dio;

    final results = await NearbyMosqueService.fetchNearby(
      lat: originLat,
      lng: originLng,
      radiusMeters: 5000,
    );

    expect(results.length, 1);
    expect(results[0].name, 'Masjid Photon');
    expect(calledUrls.any((u) => u.contains('overpass.private.coffee')), isTrue);
    expect(calledUrls.any((u) => u.contains('maps.vk.com')), isTrue);
    expect(calledUrls.any((u) => u.contains('overpass-api.de')), isTrue);
    expect(calledUrls.any((u) => u.contains('photon.komoot.io')), isTrue);
  });

  test('fetchNearby falls back to Nominatim when Overpass and Photon fail', () async {
    final dio = Dio();
    dio.httpClientAdapter = _MockAdapter((options) async {
      final url = options.uri.toString();
      if (url.contains('nominatim.openstreetmap.org')) {
        return _jsonResponse([
          {
            'osm_type': 'node',
            'osm_id': 777,
            'class': 'amenity',
            'lat': '-7.0762',
            'lon': '113.4341',
            'name': 'Masjid Nominatim',
            'address': {
              'road': 'Jl. Pondok',
              'county': 'Pamekasan',
            },
          },
        ]);
      }
      return _textResponse('error', statusCode: 503);
    });
    NearbyMosqueService.debugDio = dio;

    final results = await NearbyMosqueService.fetchNearby(
      lat: originLat,
      lng: originLng,
      radiusMeters: 5000,
    );

    expect(results.length, 1);
    expect(results[0].name, 'Masjid Nominatim');
  });

  test('fetchNearby returns stale disk cache when all providers fail', () async {
    final okDio = Dio();
    okDio.httpClientAdapter = _MockAdapter((options) async {
      if (options.uri.toString().contains('overpass.private.coffee')) {
        return _jsonResponse({
          'elements': [
            {
              'type': 'node',
              'id': 900,
              'lat': -7.0759,
              'lon': 113.4339,
              'tags': {'name': 'Masjid Cached'},
            },
          ],
        });
      }
      return _textResponse('error', statusCode: 500);
    });
    NearbyMosqueService.debugDio = okDio;

    final first = await NearbyMosqueService.fetchNearby(
      lat: originLat,
      lng: originLng,
      radiusMeters: 5000,
    );
    expect(first.length, 1);
    expect(first[0].name, 'Masjid Cached');

    // Clear in-memory cache and simulate total network outage with forceRefresh
    NearbyMosqueService.clearCache();
    final failDio = Dio();
    failDio.httpClientAdapter = _MockAdapter((options) async {
      return _textResponse('offline', statusCode: 503);
    });
    NearbyMosqueService.debugDio = failDio;

    final fallback = await NearbyMosqueService.fetchNearby(
      lat: originLat,
      lng: originLng,
      radiusMeters: 5000,
      forceRefresh: true,
    );
    expect(fallback.length, 1);
    expect(fallback[0].name, 'Masjid Cached');
  });
}
