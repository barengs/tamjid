import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';

class CompassReading {
  final double? heading;
  final int accuracy;
  final bool isAvailable;

  const CompassReading({
    required this.heading,
    required this.accuracy,
    required this.isAvailable,
  });

  const CompassReading.unavailable()
      : heading = null,
        accuracy = 0,
        isAvailable = false;
}

class QiblaService {
  static const double kaabaLat = 21.422487;
  static const double kaabaLng = 39.826206;

  static const EventChannel _compassChannel =
      EventChannel('id.or.tamjid.mobile/compass');
  static const MethodChannel _compassCheckChannel =
      MethodChannel('id.or.tamjid.mobile/location');

  static const double _deg2Rad = math.pi / 180.0;
  static const double _rad2Deg = 180.0 / math.pi;

  /// Menghitung sudut arah kiblat (0..360° searah jarum jam dari Utara sejati).
  static double calculateQiblaBearing(double lat, double lng) {
    final phi1 = lat * _deg2Rad;
    final phi2 = kaabaLat * _deg2Rad;
    final dLambda = (kaabaLng - lng) * _deg2Rad;

    final y = math.sin(dLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);

    final bearing = math.atan2(y, x) * _rad2Deg;
    return (bearing + 360.0) % 360.0;
  }

  /// Menghitung jarak great-circle ke Ka'bah dalam kilometer.
  static double calculateDistanceToKaabaKm(double lat, double lng) {
    const earthRadiusKm = 6371.0;
    final dLat = (kaabaLat - lat) * _deg2Rad;
    final dLng = (kaabaLng - lng) * _deg2Rad;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat * _deg2Rad) *
            math.cos(kaabaLat * _deg2Rad) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  /// Nama mata angin Indonesia dari sudut derajat (0..360°).
  static String cardinalDirection(double bearing) {
    const dirs = [
      'Utara',
      'Timur Laut',
      'Timur',
      'Tenggara',
      'Selatan',
      'Barat Daya',
      'Barat',
      'Barat Laut',
    ];
    final normalized = (bearing % 360.0 + 360.0) % 360.0;
    final index = ((normalized + 22.5) ~/ 45) % 8;
    return dirs[index];
  }

  /// Selisih sudut terpendek [-180, 180] dari `fromDeg` ke `toDeg`.
  static double shortestAngleDiff(double fromDeg, double toDeg) {
    var diff = ((toDeg - fromDeg + 540.0) % 360.0) - 180.0;
    if (diff < -180.0) diff += 360.0;
    return diff;
  }

  /// Stream pembacaan sensor kompas native dengan fallback aman bila sensor tidak tersedia.
  static Stream<CompassReading> compassStream() {
    late StreamController<CompassReading> controller;
    StreamSubscription<dynamic>? sub;

    controller = StreamController<CompassReading>(
      onListen: () {
        Future<void>(() async {
          try {
            final available = await _compassCheckChannel
                .invokeMethod<bool>('isCompassAvailable');
            if (available != true) {
              if (!controller.isClosed) {
                controller.add(const CompassReading.unavailable());
              }
              return;
            }
          } catch (_) {
            if (!controller.isClosed) {
              controller.add(const CompassReading.unavailable());
            }
            return;
          }

          if (controller.isClosed) return;
          try {
            sub = _compassChannel.receiveBroadcastStream().listen(
              (dynamic event) {
                if (event is Map) {
                  final available = event['available'] != false;
                  final rawHeading = event['heading'];
                  final accuracy = (event['accuracy'] as num?)?.toInt() ?? 0;
                  if (!available || rawHeading == null) {
                    controller.add(const CompassReading.unavailable());
                  } else {
                    controller.add(
                      CompassReading(
                        heading: (rawHeading as num).toDouble(),
                        accuracy: accuracy,
                        isAvailable: true,
                      ),
                    );
                  }
                }
              },
              onError: (Object _) {
                if (!controller.isClosed) {
                  controller.add(const CompassReading.unavailable());
                }
              },
            );
          } catch (_) {
            if (!controller.isClosed) {
              controller.add(const CompassReading.unavailable());
            }
          }
        });
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );

    return controller.stream;
  }
}
