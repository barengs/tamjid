import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class IbadahLocation {
  final String name;
  final String province;
  final double lat;
  final double lng;
  final double tzOffset;
  final bool isGps;

  const IbadahLocation({
    required this.name,
    required this.province,
    required this.lat,
    required this.lng,
    required this.tzOffset,
    this.isGps = false,
  });

  String get timezoneLabel {
    if ((tzOffset - 7.0).abs() < 0.1) return 'WIB';
    if ((tzOffset - 8.0).abs() < 0.1) return 'WITA';
    if ((tzOffset - 9.0).abs() < 0.1) return 'WIT';
    final sign = tzOffset >= 0 ? '+' : '-';
    final absVal = tzOffset.abs();
    return 'UTC$sign${absVal.toStringAsFixed(absVal % 1 == 0 ? 0 : 1)}';
  }
}

class IbadahLocationService {
  static const MethodChannel _locationChannel =
      MethodChannel('id.or.tamjid.mobile/location');

  static const String _prefName = 'ibadah_loc_name';
  static const String _prefProvince = 'ibadah_loc_province';
  static const String _prefLat = 'ibadah_loc_lat';
  static const String _prefLng = 'ibadah_loc_lng';
  static const String _prefTz = 'ibadah_loc_tz';
  static const String _prefIsGps = 'ibadah_loc_is_gps';

  static const IbadahLocation defaultLocation = IbadahLocation(
    name: 'Pamekasan (Panyeppen)',
    province: 'Jawa Timur',
    lat: -7.0750,
    lng: 113.4333,
    tzOffset: 7.0,
  );

  static const List<IbadahLocation> cities = [
    defaultLocation,
    IbadahLocation(
      name: 'Sampang',
      province: 'Jawa Timur',
      lat: -7.1872,
      lng: 113.2394,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Bangkalan',
      province: 'Jawa Timur',
      lat: -7.0455,
      lng: 112.7351,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Sumenep',
      province: 'Jawa Timur',
      lat: -7.0083,
      lng: 113.8606,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Surabaya',
      province: 'Jawa Timur',
      lat: -7.2575,
      lng: 112.7521,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Sidoarjo',
      province: 'Jawa Timur',
      lat: -7.4478,
      lng: 112.7183,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Gresik',
      province: 'Jawa Timur',
      lat: -7.1566,
      lng: 112.6555,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Pasuruan',
      province: 'Jawa Timur',
      lat: -7.6469,
      lng: 112.8999,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Probolinggo',
      province: 'Jawa Timur',
      lat: -7.7543,
      lng: 113.2159,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Malang',
      province: 'Jawa Timur',
      lat: -7.9666,
      lng: 112.6326,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Kediri',
      province: 'Jawa Timur',
      lat: -7.8480,
      lng: 112.0178,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Jember',
      province: 'Jawa Timur',
      lat: -8.1845,
      lng: 113.6681,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Banyuwangi',
      province: 'Jawa Timur',
      lat: -8.2192,
      lng: 114.3691,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Jakarta Pusat',
      province: 'DKI Jakarta',
      lat: -6.1865,
      lng: 106.8341,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Bogor',
      province: 'Jawa Barat',
      lat: -6.5971,
      lng: 106.8060,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Bekasi',
      province: 'Jawa Barat',
      lat: -6.2383,
      lng: 106.9756,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Tangerang',
      province: 'Banten',
      lat: -6.1783,
      lng: 106.6319,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Bandung',
      province: 'Jawa Barat',
      lat: -6.9175,
      lng: 107.6191,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Cirebon',
      province: 'Jawa Barat',
      lat: -6.7320,
      lng: 108.5523,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Semarang',
      province: 'Jawa Tengah',
      lat: -6.9667,
      lng: 110.4167,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Surakarta (Solo)',
      province: 'Jawa Tengah',
      lat: -7.5755,
      lng: 110.8243,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Yogyakarta',
      province: 'DI Yogyakarta',
      lat: -7.7956,
      lng: 110.3695,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Banda Aceh',
      province: 'Aceh',
      lat: 5.5483,
      lng: 95.3238,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Medan',
      province: 'Sumatera Utara',
      lat: 3.5952,
      lng: 98.6722,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Padang',
      province: 'Sumatera Barat',
      lat: -0.9471,
      lng: 100.4172,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Pekanbaru',
      province: 'Riau',
      lat: 0.5071,
      lng: 101.4478,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9761,
      lng: 104.7754,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Bandar Lampung',
      province: 'Lampung',
      lat: -5.3971,
      lng: 105.2668,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Pontianak',
      province: 'Kalimantan Barat',
      lat: -0.0263,
      lng: 109.3425,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Palangka Raya',
      province: 'Kalimantan Tengah',
      lat: -2.2161,
      lng: 113.9139,
      tzOffset: 7.0,
    ),
    IbadahLocation(
      name: 'Banjarmasin',
      province: 'Kalimantan Selatan',
      lat: -3.3186,
      lng: 114.5944,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Samarinda',
      province: 'Kalimantan Timur',
      lat: -0.5022,
      lng: 117.1536,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Balikpapan',
      province: 'Kalimantan Timur',
      lat: -1.2379,
      lng: 116.8529,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Denpasar',
      province: 'Bali',
      lat: -8.6705,
      lng: 115.2126,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Mataram',
      province: 'Nusa Tenggara Barat',
      lat: -8.5833,
      lng: 116.1167,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Makassar',
      province: 'Sulawesi Selatan',
      lat: -5.1477,
      lng: 119.4327,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Palu',
      province: 'Sulawesi Tengah',
      lat: -0.8917,
      lng: 119.8707,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Manado',
      province: 'Sulawesi Utara',
      lat: 1.4748,
      lng: 124.8421,
      tzOffset: 8.0,
    ),
    IbadahLocation(
      name: 'Ambon',
      province: 'Maluku',
      lat: -3.6954,
      lng: 128.1814,
      tzOffset: 9.0,
    ),
    IbadahLocation(
      name: 'Jayapura',
      province: 'Papua',
      lat: -2.5916,
      lng: 140.6690,
      tzOffset: 9.0,
    ),
  ];

  static Future<IbadahLocation> loadSavedLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(_prefName);
      final lat = prefs.getDouble(_prefLat);
      final lng = prefs.getDouble(_prefLng);
      final tz = prefs.getDouble(_prefTz);
      if (name != null && lat != null && lng != null && tz != null) {
        return IbadahLocation(
          name: name,
          province: prefs.getString(_prefProvince) ?? '',
          lat: lat,
          lng: lng,
          tzOffset: tz,
          isGps: prefs.getBool(_prefIsGps) ?? false,
        );
      }
    } catch (_) {}
    return defaultLocation;
  }

  static Future<void> saveLocation(IbadahLocation loc) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefName, loc.name);
      await prefs.setString(_prefProvince, loc.province);
      await prefs.setDouble(_prefLat, loc.lat);
      await prefs.setDouble(_prefLng, loc.lng);
      await prefs.setDouble(_prefTz, loc.tzOffset);
      await prefs.setBool(_prefIsGps, loc.isGps);
    } catch (_) {}
  }

  static IbadahLocation nearestCity(double lat, double lng) {
    var best = defaultLocation;
    var bestDist = double.infinity;
    for (final city in cities) {
      final d = _haversineKm(lat, lng, city.lat, city.lng);
      if (d < bestDist) {
        bestDist = d;
        best = city;
      }
    }
    return best;
  }

  /// Mengambil lokasi GPS perangkat via MethodChannel native.
  static Future<IbadahLocation> fetchGpsLocation() async {
    final result = await _locationChannel
        .invokeMethod<Map<dynamic, dynamic>>('getCurrentLocation');
    if (result == null || result['lat'] == null || result['lng'] == null) {
      throw PlatformException(
        code: 'NO_LOCATION',
        message: 'Koordinat GPS tidak tersedia.',
      );
    }

    final lat = (result['lat'] as num).toDouble();
    final lng = (result['lng'] as num).toDouble();
    final tzOffset = DateTime.now().timeZoneOffset.inMinutes / 60.0;
    final nearest = nearestCity(lat, lng);

    final loc = IbadahLocation(
      name: 'Lokasi GPS (sekitar ${nearest.name})',
      province: nearest.province,
      lat: lat,
      lng: lng,
      tzOffset: tzOffset,
      isGps: true,
    );
    await saveLocation(loc);
    return loc;
  }

  static double _haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }
}
