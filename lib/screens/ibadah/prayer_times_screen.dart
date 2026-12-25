import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../services/adzan_service.dart';
import '../../services/hijri_calendar_service.dart';
import '../../services/ibadah_location_service.dart';
import '../../services/prayer_time_service.dart';
import 'ibadah_location_picker.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  IbadahLocation _location = IbadahLocationService.defaultLocation;
  late DateTime _today;
  late DateTime _selectedDate;
  DateTime _now = DateTime.now();
  int _hijriOffset = 0;
  bool _isLoadingGps = false;
  AdzanSettings _adzanSettings = AdzanSettings.defaults();
  int _scheduledAlarmCount = 0;
  bool _isPlayingAdzan = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _selectedDate = _today;
    _now = now;
    _loadInitialData();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final current = DateTime.now();
      setState(() {
        _now = current;
        _today = DateTime(current.year, current.month, current.day);
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (_isPlayingAdzan) {
      AdzanService.stopPreview();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final loc = await IbadahLocationService.loadSavedLocation();
    final adzanSettings = await AdzanService.loadSettings();
    var offset = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      offset = (prefs.getInt('hijri_day_offset') ?? 0).clamp(-2, 2);
    } catch (_) {}
    final alarmCount = (adzanSettings.enabled || adzanSettings.stickyBarEnabled)
        ? await AdzanService.syncScheduledAlarms(
            location: loc,
            settings: adzanSettings,
          )
        : 0;
    if (!mounted) return;
    setState(() {
      _location = loc;
      _hijriOffset = offset;
      _adzanSettings = adzanSettings;
      _scheduledAlarmCount = alarmCount;
    });
  }

  Future<void> _updateAdzanSettings(AdzanSettings updated) async {
    setState(() => _adzanSettings = updated);
    await AdzanService.saveSettings(updated);
    final count = await AdzanService.syncScheduledAlarms(
      location: _location,
      settings: updated,
    );
    if (!mounted) return;
    setState(() => _scheduledAlarmCount = count);
  }

  Future<void> _toggleAdzanPreview() async {
    if (_isPlayingAdzan) {
      await AdzanService.stopPreview();
      if (!mounted) return;
      setState(() => _isPlayingAdzan = false);
      return;
    }

    final started = await AdzanService.playPreview();
    if (!mounted) return;
    if (started) {
      setState(() => _isPlayingAdzan = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio adzan tidak dapat diputar di perangkat ini.'),
          backgroundColor: AppTheme.rose500,
        ),
      );
    }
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
    if (gpsLoc != null &&
        (_adzanSettings.enabled || _adzanSettings.stickyBarEnabled)) {
      final count = await AdzanService.syncScheduledAlarms(
        location: gpsLoc,
        settings: _adzanSettings,
      );
      if (mounted) {
        setState(() => _scheduledAlarmCount = count);
      }
    }
  }

  void _openCityPicker() {
    showIbadahLocationPicker(
      context: context,
      currentLocation: _location,
      onSelected: (loc) async {
        setState(() => _location = loc);
        if (_adzanSettings.enabled || _adzanSettings.stickyBarEnabled) {
          final count = await AdzanService.syncScheduledAlarms(
            location: loc,
            settings: _adzanSettings,
          );
          if (mounted) {
            setState(() => _scheduledAlarmCount = count);
          }
        }
      },
      onGpsRequested: _useGpsLocation,
    );
  }

  void _shiftDate(int days) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: days));
    });
  }

  void _jumpToToday() {
    setState(() => _selectedDate = _today);
  }

  @override
  Widget build(BuildContext context) {
    final schedule = PrayerTimeService.calculate(
      date: _selectedDate,
      lat: _location.lat,
      lng: _location.lng,
      tzOffset: _location.tzOffset,
    );

    final isToday = _selectedDate == _today;
    final hijri = HijriCalendarService.fromGregorian(
      _selectedDate,
      dayOffset: _hijriOffset,
    );

    NextPrayerInfo? nextInfo;
    bool nextIsTomorrow = false;
    if (isToday) {
      nextInfo = schedule.nextPrayer(_now);
      if (nextInfo == null) {
        final tomorrowSchedule = PrayerTimeService.calculate(
          date: _today.add(const Duration(days: 1)),
          lat: _location.lat,
          lng: _location.lng,
          tzOffset: _location.tzOffset,
        );
        final subuhTomorrow = PrayerTimeEntry(
          key: 'subuh',
          name: 'Subuh (Esok)',
          arabicName: 'الصُّبْح',
          time: tomorrowSchedule.subuh,
        );
        nextInfo = NextPrayerInfo(
          entry: subuhTomorrow,
          remaining: tomorrowSchedule.subuh.difference(_now),
        );
        nextIsTomorrow = true;
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Jadwal Sholat'),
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
          _buildHeroCard(
            hijri: hijri,
            nextInfo: nextInfo,
            nextIsTomorrow: nextIsTomorrow,
            isToday: isToday,
          ),
          const SizedBox(height: 12),
          _buildDateSelector(isToday),
          const SizedBox(height: 12),
          _buildAdzanControlCard(),
          const SizedBox(height: 12),
          _buildPrayerListCard(
            schedule: schedule,
            activeKey: isToday && !nextIsTomorrow ? nextInfo?.entry.key : null,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.slate200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppTheme.emerald700,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Standar Kemenag RI (Subuh 20°, Isya 18°, Ashar Syafi\'i, Ihtiyat ±2 menit) • '
                    'Koordinat: ${_location.lat.toStringAsFixed(4)}, ${_location.lng.toStringAsFixed(4)} (${_location.timezoneLabel})',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slate600,
                      height: 1.4,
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

  Widget _buildHeroCard({
    required HijriDate hijri,
    required NextPrayerInfo? nextInfo,
    required bool nextIsTomorrow,
    required bool isToday,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.emerald900, AppTheme.emerald700],
        ),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emerald800.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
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
                  color: const Color(0xFFFEF9C3),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${_location.name} (${_location.timezoneLabel})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Ubah Kota',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            HijriCalendarService.formatGregorianFullWithPasaran(_selectedDate),
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hijri.formatIndonesian(),
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFFFEF9C3),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (isToday && nextInfo != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextIsTomorrow
                              ? 'Menuju Subuh Esok Hari'
                              : 'Sholat Berikutnya',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nextInfo.entry.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        PrayerTimeService.formatHm(nextInfo.entry.time),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFEF9C3),
                        ),
                      ),
                      Text(
                        '- ${PrayerTimeService.formatCountdown(nextInfo.remaining)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateSelector(bool isToday) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Hari Sebelumnya',
            onPressed: () => _shiftDate(-1),
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: AppTheme.emerald800,
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: isToday ? null : _jumpToToday,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Text(
                      isToday
                          ? 'Jadwal Hari Ini'
                          : HijriCalendarService.formatGregorianLong(
                              _selectedDate,
                            ),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                    if (!isToday)
                      const Text(
                        'Ketuk untuk kembali ke Hari Ini',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.emerald700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Hari Berikutnya',
            onPressed: () => _shiftDate(1),
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.emerald800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdzanControlCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: _adzanSettings.enabled
              ? AppTheme.emerald400
              : AppTheme.slate200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _adzanSettings.enabled
                      ? AppTheme.emerald700
                      : AppTheme.emerald50,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(
                  _adzanSettings.enabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_outlined,
                  size: 19,
                  color: _adzanSettings.enabled
                      ? Colors.white
                      : AppTheme.emerald700,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Audio & Notifikasi Adzan',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                    Text(
                      _adzanSettings.enabled
                          ? (_scheduledAlarmCount > 0
                              ? '$_scheduledAlarmCount pengingat waktu sholat terjadwal'
                              : 'Aktif untuk waktu sholat wajib berikutnya')
                          : 'Nonaktif — aktifkan untuk pengingat suara adzan',
                      style: const TextStyle(
                        fontSize: 11.2,
                        color: AppTheme.slate600,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _adzanSettings.enabled,
                activeThumbColor: AppTheme.emerald700,
                onChanged: (val) => _updateAdzanSettings(
                  _adzanSettings.copyWith(enabled: val),
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: AppTheme.slate100),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _adzanSettings.stickyBarEnabled
                      ? AppTheme.teal600
                      : AppTheme.slate100,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(
                  Icons.vertical_align_top_rounded,
                  size: 19,
                  color: _adzanSettings.stickyBarEnabled
                      ? Colors.white
                      : AppTheme.slate600,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tampilkan Jadwal di Top Bar',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                    Text(
                      _adzanSettings.stickyBarEnabled
                          ? 'Aktif — tampil permanen dengan hitung mundur di status bar'
                          : 'Tampilkan waktu sholat berikutnya permanen di top bar',
                      style: const TextStyle(
                        fontSize: 11.2,
                        color: AppTheme.slate600,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _adzanSettings.stickyBarEnabled,
                activeThumbColor: AppTheme.teal600,
                onChanged: (val) => _updateAdzanSettings(
                  _adzanSettings.copyWith(stickyBarEnabled: val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: OutlinedButton.icon(
              onPressed: _toggleAdzanPreview,
              icon: Icon(
                _isPlayingAdzan
                    ? Icons.stop_circle_outlined
                    : Icons.play_circle_outline_rounded,
                size: 18,
              ),
              label: Text(
                _isPlayingAdzan ? 'Hentikan Audio Adzan' : 'Putar Audio Adzan',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _isPlayingAdzan
                    ? AppTheme.rose500
                    : AppTheme.emerald700,
                side: BorderSide(
                  color: _isPlayingAdzan
                      ? AppTheme.rose500
                      : AppTheme.emerald400,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerListCard({
    required PrayerSchedule schedule,
    required String? activeKey,
  }) {
    final entries = schedule.entries;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppTheme.slate100),
            _buildPrayerRow(
              entry: entries[i],
              isNext: entries[i].key == activeKey,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrayerRow({
    required PrayerTimeEntry entry,
    required bool isNext,
  }) {
    final icon = switch (entry.key) {
      'imsak' => Icons.nights_stay_outlined,
      'subuh' => Icons.wb_twilight_rounded,
      'terbit' => Icons.wb_sunny_outlined,
      'dhuha' => Icons.wb_sunny_rounded,
      'dzuhur' => Icons.light_mode_rounded,
      'ashar' => Icons.brightness_medium_rounded,
      'maghrib' => Icons.bedtime_outlined,
      _ => Icons.dark_mode_rounded,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: isNext ? AppTheme.emerald50 : Colors.transparent,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isNext ? AppTheme.emerald700 : AppTheme.emerald50,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(
              icon,
              size: 19,
              color: isNext ? Colors.white : AppTheme.emerald700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Text(
                  entry.name,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: isNext ? FontWeight.w800 : FontWeight.w700,
                    color: isNext ? AppTheme.emerald900 : AppTheme.slate900,
                  ),
                ),
                if (isNext) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.emerald700,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Berikutnya',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              entry.arabicName,
              style: TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: isNext ? AppTheme.emerald800 : AppTheme.slate600,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            PrayerTimeService.formatHm(entry.time),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isNext ? AppTheme.emerald800 : AppTheme.slate900,
            ),
          ),
          if (AdzanSettings.wajibKeys.contains(entry.key)) ...[
            const SizedBox(width: 6),
            IconButton(
              tooltip: _adzanSettings.isPrayerEnabled(entry.key)
                  ? 'Matikan notifikasi adzan ${entry.name}'
                  : 'Aktifkan notifikasi adzan ${entry.name}',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              icon: Icon(
                _adzanSettings.enabled &&
                        _adzanSettings.isPrayerEnabled(entry.key)
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_off_outlined,
                size: 19,
                color: _adzanSettings.enabled &&
                        _adzanSettings.isPrayerEnabled(entry.key)
                    ? AppTheme.emerald700
                    : AppTheme.slate400,
              ),
              onPressed: () {
                final updatedMap =
                    Map<String, bool>.from(_adzanSettings.prayerEnabled);
                final current = _adzanSettings.isPrayerEnabled(entry.key);
                updatedMap[entry.key] = !current;
                _updateAdzanSettings(
                  _adzanSettings.copyWith(
                    enabled: !_adzanSettings.enabled && !current
                        ? true
                        : _adzanSettings.enabled,
                    prayerEnabled: updatedMap,
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
