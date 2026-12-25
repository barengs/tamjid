import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ibadah_location_service.dart';

class AdzanSettings {
  final bool enabled;
  final bool stickyBarEnabled;
  final Map<String, bool> prayerEnabled;

  const AdzanSettings({
    required this.enabled,
    this.stickyBarEnabled = false,
    required this.prayerEnabled,
  });

  static const List<String> wajibKeys = [
    'subuh',
    'dzuhur',
    'ashar',
    'maghrib',
    'isya',
  ];

  factory AdzanSettings.defaults() => const AdzanSettings(
        enabled: false,
        stickyBarEnabled: false,
        prayerEnabled: {
          'subuh': true,
          'dzuhur': true,
          'ashar': true,
          'maghrib': true,
          'isya': true,
        },
      );

  bool isPrayerEnabled(String key) => prayerEnabled[key] ?? true;

  AdzanSettings copyWith({
    bool? enabled,
    bool? stickyBarEnabled,
    Map<String, bool>? prayerEnabled,
  }) {
    return AdzanSettings(
      enabled: enabled ?? this.enabled,
      stickyBarEnabled: stickyBarEnabled ?? this.stickyBarEnabled,
      prayerEnabled: prayerEnabled ?? this.prayerEnabled,
    );
  }
}

class AdzanService {
  static const MethodChannel _channel = MethodChannel('id.or.tamjid.mobile/adzan');
  static const String _prefEnabled = 'adzan_enabled';
  static const String _prefStickyEnabled = 'adzan_sticky_bar_enabled';
  static const String _prefPrayerPrefix = 'adzan_prayer_';

  static Future<AdzanSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_prefEnabled) ?? false;
      final stickyEnabled = prefs.getBool(_prefStickyEnabled) ?? false;
      final map = <String, bool>{};
      for (final key in AdzanSettings.wajibKeys) {
        map[key] = prefs.getBool('$_prefPrayerPrefix$key') ?? true;
      }
      return AdzanSettings(
        enabled: enabled,
        stickyBarEnabled: stickyEnabled,
        prayerEnabled: map,
      );
    } catch (_) {
      return AdzanSettings.defaults();
    }
  }

  static Future<void> saveSettings(AdzanSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefEnabled, settings.enabled);
      await prefs.setBool(_prefStickyEnabled, settings.stickyBarEnabled);
      for (final key in AdzanSettings.wajibKeys) {
        await prefs.setBool(
          '$_prefPrayerPrefix$key',
          settings.isPrayerEnabled(key),
        );
      }
    } catch (_) {
      // Abaikan jika SharedPreferences gagal di lingkungan tertentu
    }
  }

  static Future<bool> playPreview() async {
    try {
      final res = await _channel.invokeMethod<bool>('playAdzanPreview');
      return res == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> stopPreview() async {
    try {
      final res = await _channel.invokeMethod<bool>('stopAdzanPreview');
      return res == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> isPlaying() async {
    try {
      final res = await _channel.invokeMethod<bool>('isAdzanPlaying');
      return res == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> cancelAllAlarms() async {
    try {
      await _channel.invokeMethod<bool>('cancelAllPrayerAlarms');
    } on MissingPluginException {
      // Abaikan di non-Android / unit test
    } on PlatformException {
      // Abaikan jika gagal membatalkan alarm
    }
  }

  /// Sinkronisasi konfigurasi alarm adzan & notifikasi jadwal sholat permanen di top bar.
  static Future<int> syncScheduledAlarms({
    required IbadahLocation location,
    required AdzanSettings settings,
    DateTime? nowOverride,
  }) async {
    try {
      final scheduled = await _channel.invokeMethod<int>(
        'syncAdzanConfig',
        {
          'enabled': settings.enabled,
          'stickyBarEnabled': settings.stickyBarEnabled,
          'locationName': location.name,
          'lat': location.lat,
          'lng': location.lng,
          'tzOffset': location.tzOffset,
          'prayerEnabled': settings.prayerEnabled,
        },
      );
      return scheduled ?? 0;
    } on MissingPluginException {
      return 0;
    } on PlatformException {
      return 0;
    }
  }

  /// Dipanggil saat aplikasi dimulai agar jadwal adzan & top bar tetap sinkron.
  static Future<void> syncOnStartup() async {
    try {
      final settings = await loadSettings();
      if (!settings.enabled && !settings.stickyBarEnabled) return;
      final location = await IbadahLocationService.loadSavedLocation();
      await syncScheduledAlarms(location: location, settings: settings);
    } catch (_) {
      // Jangan menghambat startup aplikasi
    }
  }
}
