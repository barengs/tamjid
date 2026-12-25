import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../services/ibadah_location_service.dart';
import '../../services/nearby_mosque_service.dart';
import '../../services/qibla_service.dart';
import 'ibadah_location_picker.dart';

class QiblaCompassScreen extends StatefulWidget {
  const QiblaCompassScreen({super.key});

  @override
  State<QiblaCompassScreen> createState() => _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends State<QiblaCompassScreen> {
  IbadahLocation _location = IbadahLocationService.defaultLocation;
  StreamSubscription<CompassReading>? _compassSub;

  double? _heading;
  bool _sensorAvailable = true;
  bool _hasCompassEvent = false;
  bool _isLoadingGps = false;

  List<NearbyMosque> _nearbyMosques = [];
  bool _isLoadingMosques = false;
  String? _mosqueError;
  int _mosqueRadiusMeters = 5000;
  int _mosqueRequestId = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedLocation();
    _listenCompass();
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    super.dispose();
  }

  Future<void> _loadSavedLocation() async {
    final loc = await IbadahLocationService.loadSavedLocation();
    if (!mounted) return;
    setState(() => _location = loc);
    await _loadNearbyMosques();
  }

  Future<void> _loadNearbyMosques({bool forceRefresh = false}) async {
    final reqId = ++_mosqueRequestId;
    setState(() {
      _isLoadingMosques = true;
      _mosqueError = null;
    });

    try {
      final results = await NearbyMosqueService.fetchNearby(
        lat: _location.lat,
        lng: _location.lng,
        radiusMeters: _mosqueRadiusMeters,
        forceRefresh: forceRefresh,
      );
      if (!mounted || reqId != _mosqueRequestId) return;
      setState(() {
        _nearbyMosques = results;
        _isLoadingMosques = false;
      });
    } catch (e) {
      debugPrint('NearbyMosqueService error: $e');
      if (!mounted || reqId != _mosqueRequestId) return;
      setState(() {
        _mosqueError =
            'Gagal memuat daftar masjid terdekat. Pastikan koneksi internet aktif atau buka Google Maps.';
        _isLoadingMosques = false;
      });
    }
  }

  Future<void> _openExternalMapUrl(String url) async {
    final ok = await NearbyMosqueService.openExternalUrl(url);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka aplikasi peta pada perangkat ini.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _listenCompass() {
    _compassSub = QiblaService.compassStream().listen(
      (reading) {
        if (!mounted) return;
        setState(() {
          _hasCompassEvent = true;
          _sensorAvailable = reading.isAvailable;
          _heading = reading.heading;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _hasCompassEvent = true;
          _sensorAvailable = false;
          _heading = null;
        });
      },
    );
  }

  Future<void> _useGpsLocation() async {
    if (_isLoadingGps) return;
    setState(() => _isLoadingGps = true);
    final gpsLoc = await fetchGpsLocationWithFeedback(context);
    if (!mounted) return;
    setState(() {
      _isLoadingGps = false;
      if (gpsLoc != null) {
        _location = gpsLoc;
      }
    });
    if (gpsLoc != null) {
      await _loadNearbyMosques();
    }
  }

  void _openCityPicker() {
    showIbadahLocationPicker(
      context: context,
      currentLocation: _location,
      onSelected: (loc) {
        setState(() => _location = loc);
        _loadNearbyMosques();
      },
      onGpsRequested: _useGpsLocation,
    );
  }

  void _showCalibrationDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: const Text(
          'Panduan & Kalibrasi Kompas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          '1. Pegang ponsel secara mendatar (sejajar permukaan lantai).\n'
          '2. Bila arah terasa kurang stabil, gerakkan ponsel membentuk angka 8 beberapa kali untuk mengkalibrasi sensor magnetometer.\n'
          '3. Jauhkan dari benda logam, speaker, atau casing bermagnet.\n'
          '4. Jika perangkat tidak memiliki sensor kompas, arahkan sisi atas ponsel ke arah Utara, lalu ikuti jarum Kiblat pada kompas.',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.slate700,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Mengerti',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.emerald700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDistanceKm(double km) {
    final rounded = km.round().toString();
    return rounded.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bearing = QiblaService.calculateQiblaBearing(
      _location.lat,
      _location.lng,
    );
    final distanceKm = QiblaService.calculateDistanceToKaabaKm(
      _location.lat,
      _location.lng,
    );
    final cardinal = QiblaService.cardinalDirection(bearing);

    final activeHeading = _sensorAvailable ? _heading : null;
    final diff = activeHeading != null
        ? QiblaService.shortestAngleDiff(activeHeading, bearing)
        : null;
    final isAligned = diff != null && diff.abs() <= 3.0;

    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Kompas Kiblat'),
        backgroundColor: AppTheme.emerald700,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        actions: [
          IconButton(
            tooltip: 'Pilih Kota',
            icon: const Icon(Icons.location_city_rounded),
            onPressed: _openCityPicker,
          ),
          IconButton(
            tooltip: 'Lokasi GPS',
            icon: _isLoadingGps
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.my_location_rounded),
            onPressed: _isLoadingGps ? null : _useGpsLocation,
          ),
          IconButton(
            tooltip: 'Panduan Kalibrasi',
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: _showCalibrationDialog,
          ),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.emerald800, AppTheme.emerald600],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _buildLocationStatusCard(
            bearing: bearing,
            diff: diff,
            isAligned: isAligned,
          ),
          const SizedBox(height: 14),
          _buildCompassCard(
            bearing: bearing,
            heading: activeHeading,
            isAligned: isAligned,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _telemetryCard(
                  label: 'Arah Kiblat',
                  value: '${bearing.toStringAsFixed(1)}°',
                  sub: cardinal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _telemetryCard(
                  label: 'Jarak Ka\'bah',
                  value: '${_formatDistanceKm(distanceKm)} km',
                  sub: 'Makkah',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _telemetryCard(
                  label: 'Arah Ponsel',
                  value: activeHeading != null
                      ? '${activeHeading.round()}°'
                      : 'Statis',
                  sub: activeHeading != null
                      ? QiblaService.cardinalDirection(activeHeading)
                      : 'Utara di Atas',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildNearbyMosquesCard(),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.slate200),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.explore_outlined,
                  size: 20,
                  color: AppTheme.emerald700,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Letakkan ponsel secara datar dan jauhkan dari benda logam/magnet. Jika sensor kompas terasa menyimpang, gerakkan ponsel membentuk angka 8.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.slate600,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationStatusCard({
    required double bearing,
    required double? diff,
    required bool isAligned,
  }) {
    String statusText;
    Color statusBg;
    Color statusFg;

    if (!_sensorAvailable || (_hasCompassEvent && diff == null)) {
      statusText =
          'Mode Statis (Sensor kompas tidak tersedia) • Kiblat ${bearing.toStringAsFixed(1)}° dari Utara';
      statusBg = AppTheme.amber500.withValues(alpha: 0.14);
      statusFg = const Color(0xFF92400E);
    } else if (diff == null) {
      statusText = 'Menunggu pembacaan sensor kompas...';
      statusBg = AppTheme.slate100;
      statusFg = AppTheme.slate700;
    } else if (isAligned) {
      statusText = 'Arah Kiblat Tepat! Hadap lurus ke penanda Ka\'bah';
      statusBg = AppTheme.emerald50;
      statusFg = AppTheme.emerald800;
    } else {
      final dir = diff > 0 ? 'ke kanan' : 'ke kiri';
      statusText = 'Putar ponsel $dir ${diff.abs().round()}° menuju Ka\'bah';
      statusBg = AppTheme.emerald50;
      statusFg = AppTheme.emerald900;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isAligned ? AppTheme.emerald500 : AppTheme.slate200,
          width: isAligned ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: _openCityPicker,
            borderRadius: BorderRadius.circular(4),
            child: Row(
              children: [
                Icon(
                  _location.isGps
                      ? Icons.my_location_rounded
                      : Icons.location_on_rounded,
                  size: 18,
                  color: AppTheme.emerald700,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _location.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.slate900,
                        ),
                      ),
                      Text(
                        '${_location.lat.toStringAsFixed(4)}, ${_location.lng.toStringAsFixed(4)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Ubah Kota',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emerald800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              statusText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: statusFg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompassCard({
    required double bearing,
    required double? heading,
    required bool isAligned,
  }) {
    final effectiveHeading = heading ?? 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isAligned ? AppTheme.emerald500 : AppTheme.slate200,
          width: isAligned ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.arrow_drop_down_rounded,
            size: 32,
            color: isAligned ? AppTheme.emerald600 : AppTheme.amber500,
          ),
          SizedBox(
            width: 268,
            height: 268,
            child: CustomPaint(
              painter: _QiblaDialPainter(
                qiblaBearing: bearing,
                heading: effectiveHeading,
                isAligned: isAligned,
              ),
              child: Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isAligned ? AppTheme.emerald700 : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isAligned
                          ? AppTheme.emerald700
                          : AppTheme.emerald600,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'كعبة',
                      style: TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: isAligned ? Colors.white : AppTheme.emerald900,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            heading == null
                ? 'Utara berada di bagian atas kompas'
                : 'Sejajarkan ikon arah Kiblat dengan penunjuk atas',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.slate500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _telemetryCard({
    required String label,
    required String value,
    required String sub,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.slate500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.slate900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.emerald700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyMosquesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.emerald50,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(
                  Icons.mosque_rounded,
                  size: 18,
                  color: AppTheme.emerald700,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Masjid Terdekat',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                    Text(
                      'Sekitar ${_location.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slate500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang masjid terdekat',
                visualDensity: VisualDensity.compact,
                onPressed: _isLoadingMosques
                    ? null
                    : () => _loadNearbyMosques(forceRefresh: true),
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 20,
                  color: AppTheme.emerald700,
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openExternalMapUrl(
                  NearbyMosqueService.googleMapsSearchUrl(
                    _location.lat,
                    _location.lng,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.emerald800,
                  side: const BorderSide(color: AppTheme.emerald400),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                icon: const Icon(Icons.map_rounded, size: 15),
                label: const Text(
                  'Buka Maps',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'Radius:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.slate600,
                ),
              ),
              const SizedBox(width: 8),
              for (final r in [2000, 5000, 10000])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () {
                      if (_mosqueRadiusMeters == r) return;
                      setState(() => _mosqueRadiusMeters = r);
                      _loadNearbyMosques();
                    },
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _mosqueRadiusMeters == r
                            ? AppTheme.emerald700
                            : AppTheme.slate50,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: _mosqueRadiusMeters == r
                              ? AppTheme.emerald700
                              : AppTheme.slate200,
                        ),
                      ),
                      child: Text(
                        '${r ~/ 1000} km',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _mosqueRadiusMeters == r
                              ? Colors.white
                              : AppTheme.slate700,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoadingMosques)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.emerald600,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Mencari masjid terdekat...',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.slate600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else if (_mosqueError != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.slate50,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppTheme.slate200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _mosqueError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slate600,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _loadNearbyMosques(forceRefresh: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.emerald800,
                          side: const BorderSide(color: AppTheme.emerald400),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text(
                          'Coba Lagi',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _openExternalMapUrl(
                          NearbyMosqueService.googleMapsSearchUrl(
                            _location.lat,
                            _location.lng,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.emerald700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        icon: const Icon(Icons.map_rounded, size: 16),
                        label: const Text(
                          'Cari di Google Maps',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else if (_nearbyMosques.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.slate50,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppTheme.slate200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Belum ada masjid terdata dalam radius ${_mosqueRadiusMeters ~/ 1000} km.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slate600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => _openExternalMapUrl(
                        NearbyMosqueService.googleMapsSearchUrl(
                          _location.lat,
                          _location.lng,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.emerald800,
                        side: const BorderSide(color: AppTheme.emerald400),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      icon: const Icon(Icons.map_rounded, size: 16),
                      label: const Text(
                        'Cari di Google Maps',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < _nearbyMosques.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _buildMosqueTile(_nearbyMosques[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildMosqueTile(NearbyMosque mosque) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.slate50,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: AppTheme.emerald100),
            ),
            child: const Icon(
              Icons.mosque_rounded,
              size: 18,
              color: AppTheme.emerald700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mosque.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.slate900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  mosque.address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.slate500,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${mosque.formattedDistance} • ${mosque.directionLabel}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emerald800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () =>
                _openExternalMapUrl(mosque.googleMapsDirectionsUrl),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.emerald700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            icon: const Icon(Icons.directions_rounded, size: 15),
            label: const Text(
              'Rute',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  final double qiblaBearing;
  final double heading;
  final bool isAligned;

  const _QiblaDialPainter({
    required this.qiblaBearing,
    required this.heading,
    required this.isAligned,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 4;
    final dialRotationRad = -heading * math.pi / 180.0;

    // Lingkaran luar dial
    final outerBg = Paint()
      ..color = const Color(0xFFF8FAFC)
      ..style = PaintingStyle.fill;
    final outerStroke = Paint()
      ..color = isAligned ? AppTheme.emerald500 : AppTheme.slate300
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(center, radius, outerBg);
    canvas.drawCircle(center, radius, outerStroke);

    // Ring dalam tipis
    final innerStroke = Paint()
      ..color = AppTheme.slate200
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, radius * 0.72, innerStroke);

    // Skala derajat dan huruf mata angin berputar sesuai heading
    final tickMinor = Paint()
      ..color = AppTheme.slate300
      ..strokeWidth = 1.1;
    final tickMajor = Paint()
      ..color = AppTheme.slate600
      ..strokeWidth = 2.0;

    for (var deg = 0; deg < 360; deg += 5) {
      final isMajor = deg % 30 == 0;
      final isCardinal = deg % 90 == 0;
      final angle = deg * math.pi / 180.0 + dialRotationRad - math.pi / 2;
      final outerPt = Offset(
        center.dx + math.cos(angle) * (radius - 4),
        center.dy + math.sin(angle) * (radius - 4),
      );
      final innerLen = isCardinal ? 14.0 : (isMajor ? 10.0 : 5.5);
      final innerPt = Offset(
        center.dx + math.cos(angle) * (radius - 4 - innerLen),
        center.dy + math.sin(angle) * (radius - 4 - innerLen),
      );
      canvas.drawLine(outerPt, innerPt, isMajor ? tickMajor : tickMinor);
    }

    const cardinalLabels = {
      0: ('U', AppTheme.rose500),
      90: ('T', AppTheme.slate700),
      180: ('S', AppTheme.slate700),
      270: ('B', AppTheme.slate700),
    };

    for (final entry in cardinalLabels.entries) {
      final angle =
          entry.key * math.pi / 180.0 + dialRotationRad - math.pi / 2;
      final pos = Offset(
        center.dx + math.cos(angle) * (radius - 29),
        center.dy + math.sin(angle) * (radius - 29),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: entry.value.$1,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: entry.value.$2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2),
      );
    }

    // Jarum penunjuk Ka'bah (sudut qiblaBearing relatif terhadap utara kompas)
    final qiblaAngle = qiblaBearing * math.pi / 180.0 + dialRotationRad - math.pi / 2;
    final needleTip = Offset(
      center.dx + math.cos(qiblaAngle) * (radius - 16),
      center.dy + math.sin(qiblaAngle) * (radius - 16),
    );
    final needleTail = Offset(
      center.dx - math.cos(qiblaAngle) * (radius * 0.35),
      center.dy - math.sin(qiblaAngle) * (radius * 0.35),
    );

    final qiblaPaint = Paint()
      ..color = isAligned ? AppTheme.emerald600 : AppTheme.emerald700
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(needleTail, needleTip, qiblaPaint);

    // Kepala panah jarum Kiblat
    final arrowHead = Path();
    const headLen = 14.0;
    const headSpread = 0.42;
    arrowHead.moveTo(needleTip.dx, needleTip.dy);
    arrowHead.lineTo(
      needleTip.dx - headLen * math.cos(qiblaAngle - headSpread),
      needleTip.dy - headLen * math.sin(qiblaAngle - headSpread),
    );
    arrowHead.lineTo(
      needleTip.dx - headLen * math.cos(qiblaAngle + headSpread),
      needleTip.dy - headLen * math.sin(qiblaAngle + headSpread),
    );
    arrowHead.close();
    canvas.drawPath(
      arrowHead,
      Paint()
        ..color = isAligned ? AppTheme.emerald600 : AppTheme.emerald700
        ..style = PaintingStyle.fill,
    );

    // Penanda kotak Ka'bah emas pada ujung jalur Kiblat
    final kaabaMarkerCenter = Offset(
      center.dx + math.cos(qiblaAngle) * (radius - 42),
      center.dy + math.sin(qiblaAngle) * (radius - 42),
    );
    canvas.drawCircle(
      kaabaMarkerCenter,
      7,
      Paint()
        ..color = AppTheme.amber500
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) {
    return oldDelegate.qiblaBearing != qiblaBearing ||
        oldDelegate.heading != heading ||
        oldDelegate.isAligned != isAligned;
  }
}
