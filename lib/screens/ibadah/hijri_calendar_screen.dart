import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../services/hijri_calendar_service.dart';

class HijriCalendarScreen extends StatefulWidget {
  const HijriCalendarScreen({super.key});

  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  static const String _prefDayOffset = 'hijri_day_offset';

  int _dayOffset = 0;
  late DateTime _today;
  late DateTime _selectedDate;
  late int _viewHijriYear;
  late int _viewHijriMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _selectedDate = _today;
    final initialHijri = HijriCalendarService.fromGregorian(_today);
    _viewHijriYear = initialHijri.year;
    _viewHijriMonth = initialHijri.month;
    _loadOffset();
  }

  Future<void> _loadOffset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final offset = (prefs.getInt(_prefDayOffset) ?? 0).clamp(-2, 2);
      if (!mounted) return;
      final adjustedHijri =
          HijriCalendarService.fromGregorian(_selectedDate, dayOffset: offset);
      setState(() {
        _dayOffset = offset;
        _viewHijriYear = adjustedHijri.year;
        _viewHijriMonth = adjustedHijri.month;
      });
    } catch (_) {}
  }

  Future<void> _saveOffset(int newOffset) async {
    final clamped = newOffset.clamp(-2, 2);
    final adjustedHijri =
        HijriCalendarService.fromGregorian(_selectedDate, dayOffset: clamped);
    setState(() {
      _dayOffset = clamped;
      _viewHijriYear = adjustedHijri.year;
      _viewHijriMonth = adjustedHijri.month;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefDayOffset, clamped);
    } catch (_) {}
  }

  void _jumpToToday() {
    final now = DateTime.now();
    final cleanToday = DateTime(now.year, now.month, now.day);
    final hijri =
        HijriCalendarService.fromGregorian(cleanToday, dayOffset: _dayOffset);
    setState(() {
      _today = cleanToday;
      _selectedDate = cleanToday;
      _viewHijriYear = hijri.year;
      _viewHijriMonth = hijri.month;
    });
  }

  void _changeHijriMonth(int delta) {
    var m = _viewHijriMonth + delta;
    var y = _viewHijriYear;
    while (m < 1) {
      m += 12;
      y -= 1;
    }
    while (m > 12) {
      m -= 12;
      y += 1;
    }
    setState(() {
      _viewHijriMonth = m;
      _viewHijriYear = y;
    });
  }

  void _showOffsetSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.slate300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Koreksi Tanggal Hijriah (Hilal)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.slate900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Sesuaikan jika penetapan awal bulan berdasarkan rukyatul hilal berbeda ±1–2 hari dari perhitungan hisab.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.slate500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [-2, -1, 0, 1, 2].map((val) {
                  final selected = _dayOffset == val;
                  final label = val == 0
                      ? 'Standar (0)'
                      : (val > 0 ? '+$val Hari' : '$val Hari');
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) {
                      _saveOffset(val);
                      Navigator.pop(ctx);
                    },
                    selectedColor: AppTheme.emerald700,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected ? AppTheme.emerald700 : AppTheme.slate300,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppTheme.slate700,
                    ),
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedHijri = HijriCalendarService.fromGregorian(
      _selectedDate,
      dayOffset: _dayOffset,
    );
    final selectedEvents =
        HijriCalendarService.eventsForDate(selectedHijri, _selectedDate);

    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Kalender Hijriah'),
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
            tooltip: 'Hari Ini',
            icon: const Icon(Icons.today_rounded),
            onPressed: _jumpToToday,
          ),
          IconButton(
            tooltip: 'Koreksi Hilal',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _showOffsetSheet,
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
          _buildHeroCard(selectedHijri, selectedEvents),
          const SizedBox(height: 14),
          _buildCalendarGridCard(),
          const SizedBox(height: 14),
          _buildSelectedDetailCard(selectedHijri, selectedEvents),
          const SizedBox(height: 14),
          _buildMonthEventsCard(),
        ],
      ),
    );
  }

  Widget _buildHeroCard(HijriDate hijri, List<HijriEvent> events) {
    final isToday = _selectedDate == _today;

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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isToday ? 'Hari Ini' : 'Tanggal Dipilih',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              if (_dayOffset != 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.amber500.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Koreksi ${_dayOffset > 0 ? "+$_dayOffset" : _dayOffset} hr',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFEF3C7),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              hijri.formatArabic(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 25,
                fontWeight: FontWeight.w400,
                color: Color(0xFFFEF9C3),
                height: 1.7,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hijri.formatIndonesian(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            HijriCalendarService.formatGregorianFullWithPasaran(_selectedDate),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (events.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: events.map((ev) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ev.isMajor
                        ? AppTheme.amber500.withValues(alpha: 0.25)
                        : Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    ev.title,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: ev.isMajor
                          ? const Color(0xFFFEF3C7)
                          : Colors.white,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCalendarGridCard() {
    final daysCount = HijriCalendarService.daysInHijriMonth(
      _viewHijriYear,
      _viewHijriMonth,
    );
    final firstGreg = HijriCalendarService.toGregorian(
      HijriDate(year: _viewHijriYear, month: _viewHijriMonth, day: 1),
      dayOffset: _dayOffset,
    );
    final lastGreg = HijriCalendarService.toGregorian(
      HijriDate(year: _viewHijriYear, month: _viewHijriMonth, day: daysCount),
      dayOffset: _dayOffset,
    );

    final leadingEmpty = firstGreg.weekday % 7; // 0 = Ahad, ..., 6 = Sabtu
    final monthName = HijriCalendarService.hijriMonthsId[_viewHijriMonth - 1];
    final arabicMonth =
        HijriCalendarService.hijriMonthsArabic[_viewHijriMonth - 1];

    final gregSpan = firstGreg.month == lastGreg.month &&
            firstGreg.year == lastGreg.year
        ? '${HijriCalendarService.gregorianMonthsId[firstGreg.month - 1]} ${firstGreg.year}'
        : '${HijriCalendarService.gregorianMonthsShort[firstGreg.month - 1]} ${firstGreg.year} – '
            '${HijriCalendarService.gregorianMonthsShort[lastGreg.month - 1]} ${lastGreg.year}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Bulan Sebelumnya',
                onPressed: () => _changeHijriMonth(-1),
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.emerald50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppTheme.emerald800,
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        arabicMonth,
                        style: const TextStyle(
                          fontFamily: 'AmiriQuran',
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.emerald800,
                          height: 1.5,
                        ),
                      ),
                    ),
                    Text(
                      '$monthName $_viewHijriYear H',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.slate900,
                      ),
                    ),
                    Text(
                      gregSpan,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slate500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Bulan Berikutnya',
                onPressed: () => _changeHijriMonth(1),
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.emerald50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.emerald800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(7, (idx) {
              final label = HijriCalendarService.weekdaysShort[idx];
              Color color = AppTheme.slate600;
              if (idx == 0) color = AppTheme.rose500;
              if (idx == 5) color = AppTheme.emerald700;
              return Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 4,
              childAspectRatio: 0.92,
            ),
            itemCount: leadingEmpty + daysCount,
            itemBuilder: (_, index) {
              if (index < leadingEmpty) {
                return const SizedBox.shrink();
              }
              final hijriDay = index - leadingEmpty + 1;
              final hijriDate = HijriDate(
                year: _viewHijriYear,
                month: _viewHijriMonth,
                day: hijriDay,
              );
              final gregDate = HijriCalendarService.toGregorian(
                hijriDate,
                dayOffset: _dayOffset,
              );
              final isSelected = gregDate == _selectedDate;
              final isToday = gregDate == _today;
              final dayEvents =
                  HijriCalendarService.eventsForDate(hijriDate, gregDate);
              final hasMajor = dayEvents.any((e) => e.isMajor);
              final isAyyamulBidh = hijriDay >= 13 &&
                  hijriDay <= 15 &&
                  !(_viewHijriMonth == 12 && hijriDay == 13) &&
                  _viewHijriMonth != 9;

              return InkWell(
                onTap: () => setState(() => _selectedDate = gregDate),
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.emerald700
                        : (isToday
                            ? AppTheme.emerald50
                            : Colors.transparent),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.emerald700
                          : (isToday
                              ? AppTheme.emerald500
                              : AppTheme.slate100),
                      width: isToday && !isSelected ? 1.4 : 1.0,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$hijriDay',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : (gregDate.weekday == DateTime.sunday
                                  ? AppTheme.rose500
                                  : AppTheme.slate900),
                        ),
                      ),
                      Text(
                        gregDate.day == 1
                            ? '${gregDate.day}/${gregDate.month}'
                            : '${gregDate.day}',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white70
                              : AppTheme.slate500,
                        ),
                      ),
                      if (hasMajor || isAyyamulBidh) ...[
                        const SizedBox(height: 2),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? Colors.white
                                : (hasMajor
                                    ? AppTheme.amber500
                                    : AppTheme.teal500),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.slate100),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _legendDot(AppTheme.emerald600, 'Hari Ini'),
              _legendDot(AppTheme.amber500, 'Hari Besar'),
              _legendDot(AppTheme.teal500, 'Ayyamul Bidh'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.slate600,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedDetailCard(HijriDate hijri, List<HijriEvent> events) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_note_rounded,
                size: 18,
                color: AppTheme.emerald700,
              ),
              const SizedBox(width: 8),
              const Text(
                'Detail Tanggal Terpilih',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.slate900,
                ),
              ),
              const Spacer(),
              Text(
                HijriCalendarService.pasaranName(_selectedDate),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.emerald700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${hijri.formatIndonesian()} • '
            '${HijriCalendarService.formatGregorianFullWithPasaran(_selectedDate)}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.slate800,
            ),
          ),
          if (events.isEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Tidak ada catatan hari besar atau puasa sunnah khusus pada tanggal ini.',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.slate500,
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            for (final ev in events)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ev.isMajor
                      ? AppTheme.amber500.withValues(alpha: 0.08)
                      : AppTheme.emerald50,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: ev.isMajor
                        ? AppTheme.amber500.withValues(alpha: 0.35)
                        : AppTheme.emerald100,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ev.title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: ev.isMajor
                            ? const Color(0xFF92400E)
                            : AppTheme.emerald900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ev.description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slate600,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthEventsCard() {
    final daysCount = HijriCalendarService.daysInHijriMonth(
      _viewHijriYear,
      _viewHijriMonth,
    );
    final monthName = HijriCalendarService.hijriMonthsId[_viewHijriMonth - 1];
    final items = <({int day, DateTime greg, HijriEvent event})>[];

    for (var d = 1; d <= daysCount; d++) {
      final h = HijriDate(year: _viewHijriYear, month: _viewHijriMonth, day: d);
      final g = HijriCalendarService.toGregorian(h, dayOffset: _dayOffset);
      final evs = HijriCalendarService.eventsForDate(h, g);
      for (final e in evs) {
        if (e.isMajor || (d == 13 && e.title.contains('Ayyamul Bidh'))) {
          items.add((
            day: d,
            greg: g,
            event: e.title.contains('Ayyamul Bidh')
                ? const HijriEvent(
                    title: 'Puasa Sunnah Ayyamul Bidh (13–15)',
                    description:
                        'Disunnahkan berpuasa 3 hari di pertengahan bulan Hijriah.',
                  )
                : e,
          ));
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                size: 18,
                color: AppTheme.amber500,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Momen & Hari Besar Bulan $monthName',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.slate900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Text(
              'Tidak ada momen khusus pada bulan ini.',
              style: TextStyle(fontSize: 12, color: AppTheme.slate500),
            )
          else
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => setState(() => _selectedDate = item.greg),
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.slate50,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.slate200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: item.event.isMajor
                                ? AppTheme.amber500.withValues(alpha: 0.16)
                                : AppTheme.emerald50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${item.day}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: item.event.isMajor
                                      ? const Color(0xFF92400E)
                                      : AppTheme.emerald800,
                                ),
                              ),
                              Text(
                                monthName.length > 6
                                    ? monthName.substring(0, 3)
                                    : monthName,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slate600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.event.title,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slate900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                HijriCalendarService.formatGregorianLong(
                                  item.greg,
                                ),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.slate500,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
