import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../models/kesantrian.dart';
import '../models/santri.dart';
import '../providers/finance_provider.dart';
import '../providers/kesantrian_provider.dart';
import '../screens/finance/bills_screen.dart';
import '../screens/finance/mutation_screen.dart';
import '../screens/finance/topup_screen.dart';
import '../screens/kamtib/leave_screen.dart';
import '../screens/kamtib/violation_screen.dart';

enum StudentQuickTab { kepesantrenan, pendidikan, presensi, keuangan, kamtib }

/// Baris tombol cepat sejajar di bawah kartu santri
class StudentQuickActionBar extends StatelessWidget {
  final StudentQuickTab selectedTab;
  final ValueChanged<StudentQuickTab> onSelect;

  const StudentQuickActionBar({
    super.key,
    required this.selectedTab,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _QuickTabButton(
            label: 'Biodata',
            icon: Icons.mosque_rounded,
            accentColor: AppTheme.emerald600,
            isSelected: selectedTab == StudentQuickTab.kepesantrenan,
            onTap: () => onSelect(StudentQuickTab.kepesantrenan),
          ),
          const SizedBox(width: 8),
          _QuickTabButton(
            label: 'Pendidikan',
            icon: Icons.school_rounded,
            accentColor: AppTheme.indigo500,
            isSelected: selectedTab == StudentQuickTab.pendidikan,
            onTap: () => onSelect(StudentQuickTab.pendidikan),
          ),
          const SizedBox(width: 8),
          _QuickTabButton(
            label: 'Presensi',
            icon: Icons.fact_check_rounded,
            accentColor: AppTheme.teal600,
            isSelected: selectedTab == StudentQuickTab.presensi,
            onTap: () => onSelect(StudentQuickTab.presensi),
          ),
          const SizedBox(width: 8),
          _QuickTabButton(
            label: 'Keuangan',
            icon: Icons.account_balance_wallet_rounded,
            accentColor: AppTheme.amber500,
            isSelected: selectedTab == StudentQuickTab.keuangan,
            onTap: () => onSelect(StudentQuickTab.keuangan),
          ),
          const SizedBox(width: 8),
          _QuickTabButton(
            label: 'Kamtib',
            icon: Icons.shield_rounded,
            accentColor: AppTheme.rose500,
            isSelected: selectedTab == StudentQuickTab.kamtib,
            onTap: () => onSelect(StudentQuickTab.kamtib),
          ),
        ],
      ),
    );
  }
}

class _QuickTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickTabButton({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? accentColor : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? accentColor : AppTheme.slate200,
              width: isSelected ? 1.2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.2)
                      : accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 15,
                  color: isSelected ? Colors.white : accentColor,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppTheme.slate700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Panel Kepesantrenan: Biodata Lengkap & Domisili Asrama Santri
class StudentKepesantrenanPanel extends StatelessWidget {
  final Student student;
  final HostelRoomInfo? eduInfo;

  const StudentKepesantrenanPanel({
    super.key,
    required this.student,
    this.eduInfo,
  });

  String _formatGender(String? g) {
    if (g == null || g.trim().isEmpty) return 'Belum diisi';
    final lower = g.trim().toLowerCase();
    if (lower == 'l' || lower == 'male' || lower == 'laki-laki') {
      return 'Laki-laki';
    }
    if (lower == 'p' || lower == 'female' || lower == 'perempuan') {
      return 'Perempuan';
    }
    return g;
  }

  String _formatTtl() {
    final place = student.bornIn?.trim();
    final date = student.birthDateFormatted;
    if (place != null && place.isNotEmpty && date != '-') {
      return '$place, $date';
    }
    if (place != null && place.isNotEmpty) return place;
    return date;
  }

  String _formatFullAddress() {
    final parts = <String>[];
    if (student.address != null && student.address!.trim().isNotEmpty) {
      parts.add(student.address!.trim());
    }
    if (student.village != null && student.village!.trim().isNotEmpty) {
      parts.add('Desa/Kel. ${student.village!.trim()}');
    }
    if (student.district != null && student.district!.trim().isNotEmpty) {
      parts.add('Kec. ${student.district!.trim()}');
    }
    if (student.postalCode != null && student.postalCode!.trim().isNotEmpty) {
      parts.add('Kode Pos ${student.postalCode!.trim()}');
    }
    return parts.isEmpty ? 'Belum dilengkapi' : parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final isMatching = eduInfo == null ||
        eduInfo!.studentId == null ||
        eduInfo!.studentId == student.id;
    final validEduInfo = isMatching ? eduInfo : null;

    final programName = student.programName ?? validEduInfo?.programName;
    final hostelName = validEduInfo?.hostelName ?? student.hostelName;
    final roomName = validEduInfo?.roomName;
    final roomCapacity = validEduInfo?.roomCapacity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu 1: Domisili & Kepesantrenan
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardHeader(
                icon: Icons.mosque_rounded,
                iconColor: AppTheme.emerald600,
                title: 'Domisili & Kepesantrenan',
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppTheme.slate100),
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.auto_stories_rounded,
                label: 'Program Pesantren',
                value: (programName != null && programName.isNotEmpty)
                    ? programName
                    : 'Belum ditentukan',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.apartment_rounded,
                label: 'Asrama',
                value: (hostelName != null && hostelName.isNotEmpty)
                    ? hostelName
                    : 'Asrama Belum Ditentukan',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.meeting_room_rounded,
                label: 'Kamar',
                value: (roomName != null && roomName.isNotEmpty)
                    ? roomName
                    : 'Kamar Belum Ditentukan',
              ),
              if (roomCapacity != null) ...[
                const SizedBox(height: 10),
                _InfoRow(
                  icon: Icons.groups_rounded,
                  label: 'Kapasitas Kamar',
                  value: '$roomCapacity santri',
                ),
              ],
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.verified_user_outlined,
                label: 'Status Santri',
                value: student.statusLabel,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kartu 2: Biodata & Identitas Santri
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.emerald600, AppTheme.emerald500],
                      ),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: student.photoUrl != null
                          ? Image.network(
                              student.photoUrl!,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              errorBuilder: (_, _, _) =>
                                  _InitialBox(name: student.firstName, size: 20),
                            )
                          : _InitialBox(name: student.firstName, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'NIS: ${student.nis}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.emerald700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(
                    label: student.statusLabel,
                    bgColor: AppTheme.emerald50,
                    textColor: AppTheme.emerald800,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppTheme.slate100),
              const SizedBox(height: 14),
              _InfoRow(
                icon: Icons.badge_outlined,
                label: 'NIK',
                value: (student.nik != null && student.nik!.isNotEmpty)
                    ? student.nik!
                    : '-',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.credit_card_outlined,
                label: 'No. KK',
                value: (student.kk != null && student.kk!.isNotEmpty)
                    ? student.kk!
                    : '-',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.wc_rounded,
                label: 'Jenis Kelamin',
                value: _formatGender(student.gender),
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.cake_outlined,
                label: 'Tempat, Tgl Lahir',
                value: _formatTtl(),
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Angkatan',
                value: (student.period != null && student.period!.isNotEmpty)
                    ? student.period!
                    : '-',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'No. HP / Telp',
                value: (student.phone != null && student.phone!.isNotEmpty)
                    ? student.phone!
                    : '-',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.history_edu_rounded,
                label: 'Pendidikan Terakhir',
                value: (student.lastEducation != null &&
                        student.lastEducation!.isNotEmpty)
                    ? student.lastEducation!
                    : '-',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.location_on_outlined,
                label: 'Alamat Lengkap',
                value: _formatFullAddress(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Panel Pendidikan: Info Pendidikan Aktif, Rombel, Rapor & Riwayat Kelas (Tarbiyah)
class StudentPendidikanPanel extends StatelessWidget {
  final Student student;
  final HostelRoomInfo? eduInfo;
  final StudentEducationHistory? historyData;
  final bool isLoading;
  final VoidCallback? onOpenPresensi;

  const StudentPendidikanPanel({
    super.key,
    required this.student,
    this.eduInfo,
    this.historyData,
    required this.isLoading,
    this.onOpenPresensi,
  });

  @override
  Widget build(BuildContext context) {
    final isMatchingEdu = eduInfo == null ||
        eduInfo!.studentId == null ||
        eduInfo!.studentId == student.id;
    final validEduInfo = isMatchingEdu ? eduInfo : null;

    final isMatchingHist = historyData == null ||
        historyData!.studentId == null ||
        historyData!.studentId == student.id;
    final data = isMatchingHist ? historyData : null;

    final institutionName = validEduInfo?.institutionName;
    final className = validEduInfo?.className ??
        (student.className.isNotEmpty ? student.className : null);
    final classGroupName = validEduInfo?.classGroupName;
    final academicYear = validEduInfo?.academicYear;
    final programName = student.programName ?? validEduInfo?.programName;

    final current = data?.currentClass;
    final reports = data?.reports ?? [];
    final history = data?.history ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu 1: Info Pendidikan Aktif
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardHeader(
                icon: Icons.school_rounded,
                iconColor: AppTheme.indigo500,
                title: 'Info Pendidikan Aktif',
                trailing: _StatusBadge(
                  label: student.statusLabel.toUpperCase(),
                  bgColor: AppTheme.emerald50,
                  textColor: AppTheme.emerald700,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppTheme.slate100),
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.account_balance_rounded,
                label: 'Lembaga / Sekolah',
                value: institutionName ?? programName ?? 'Pendidikan Pesantren',
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.class_rounded,
                label: 'Kelas / Tingkat',
                value: className ?? '-',
              ),
              if (classGroupName != null && classGroupName.isNotEmpty) ...[
                const SizedBox(height: 10),
                _InfoRow(
                  icon: Icons.groups_2_outlined,
                  label: 'Rombel',
                  value: classGroupName,
                ),
              ],
              if (academicYear != null && academicYear.isNotEmpty) ...[
                const SizedBox(height: 10),
                _InfoRow(
                  icon: Icons.calendar_month_rounded,
                  label: 'Tahun Ajaran',
                  value: academicYear,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kartu 2: Pendidikan, Rapor & Riwayat Kelas (Tarbiyah)
        if (isLoading && data == null)
          const _SectionCard(
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.indigo500,
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Memuat data pendidikan & rapor dari Tarbiyah...',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                ),
              ],
            ),
          )
        else
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardHeader(
                  icon: Icons.menu_book_rounded,
                  iconColor: AppTheme.indigo500,
                  title: 'Pendidikan & Rapor (Tarbiyah)',
                  trailing: (data?.isOffline == true)
                      ? _StatusBadge(
                          label: 'Offline Cache',
                          bgColor: Colors.amber.shade50,
                          textColor: Colors.amber.shade800,
                        )
                      : null,
                ),
                const SizedBox(height: 12),

                if (current != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.emerald50,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.emerald100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${current.classGroup}${current.gradeLevel != null ? ' (${current.gradeLevel})' : ''}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.emerald900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${current.institution} • Ruang ${current.classroom}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.emerald800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Wali Kelas: ${current.homeroomTeacher} • TA ${current.academicYear}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.emerald700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Belum ada penempatan rombel aktif pada tahun ajaran ini.',
                    style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                  ),
                ],

                if (reports.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Rekap Rapor Terakhir',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.slate700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...reports.map(
                    (r) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.slate50,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: AppTheme.slate200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${r.quarter} • TA ${r.academicYear}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.slate800,
                                  ),
                                ),
                                Text(
                                  r.classGroup,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.slate500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Rata-rata: ${r.averageScore ?? '-'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.emerald700,
                                ),
                              ),
                              if (r.rank != null)
                                Text(
                                  'Peringkat #${r.rank}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.slate500,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                if (history.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Riwayat Penempatan Kelas',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.slate700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...history.map(
                    (h) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.slate50,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: AppTheme.slate200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${h.institution} • ${h.classGroup}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.slate800,
                                  ),
                                ),
                                Text(
                                  'TA ${h.academicYear} • Wali: ${h.homeroomTeacher}',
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
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: h.status.toLowerCase() == 'aktif'
                                  ? AppTheme.emerald100
                                  : AppTheme.slate200,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              h.status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: h.status.toLowerCase() == 'aktif'
                                    ? AppTheme.emerald800
                                    : AppTheme.slate700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                if (onOpenPresensi != null) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onOpenPresensi,
                      icon: const Icon(Icons.fact_check_rounded, size: 18),
                      label: const Text('Lihat Presensi Siswa'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.teal600,
                        side: const BorderSide(color: AppTheme.teal600),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Panel Presensi Siswa: Ringkasan & Riwayat Kehadiran KBM dari Tarbiyah
class StudentPresensiPanel extends StatefulWidget {
  final KesantrianProvider kesantrianProvider;

  const StudentPresensiPanel({
    super.key,
    required this.kesantrianProvider,
  });

  @override
  State<StudentPresensiPanel> createState() => _StudentPresensiPanelState();
}

class _StudentPresensiPanelState extends State<StudentPresensiPanel> {
  String _filter = 'all';

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'hadir':
        return AppTheme.emerald600;
      case 'izin':
        return AppTheme.teal600;
      case 'sakit':
        return AppTheme.amber500;
      case 'alpa':
      case 'alpha':
        return AppTheme.rose500;
      default:
        return AppTheme.slate600;
    }
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '-';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd MMM yyyy').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final presenceList = widget.kesantrianProvider.presenceList;
    final isLoading = widget.kesantrianProvider.isLoadingPresence;

    final totalHadir =
        presenceList.where((p) => p.status == 'hadir').length;
    final totalIzin =
        presenceList.where((p) => p.status == 'izin').length;
    final totalSakit =
        presenceList.where((p) => p.status == 'sakit').length;
    final totalAlpa = presenceList
        .where((p) => p.status == 'alpa' || p.status == 'alpha')
        .length;
    final totalAll = presenceList.length;
    final hadirPct = totalAll > 0 ? ((totalHadir / totalAll) * 100).round() : 0;

    final filtered = presenceList.where((p) {
      if (_filter == 'all') return true;
      if (_filter == 'alpa') return p.status == 'alpa' || p.status == 'alpha';
      return p.status == _filter;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu 1: Ringkasan Kehadiran
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardHeader(
                icon: Icons.fact_check_rounded,
                iconColor: AppTheme.teal600,
                title: 'Ringkasan Presensi Siswa (Tarbiyah)',
                trailing: totalAll > 0
                    ? _StatusBadge(
                        label: '$hadirPct% Hadir',
                        bgColor: AppTheme.emerald50,
                        textColor: AppTheme.emerald700,
                      )
                    : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _PresenceCountBox(
                      label: 'Hadir',
                      count: totalHadir,
                      color: AppTheme.emerald600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PresenceCountBox(
                      label: 'Izin',
                      count: totalIzin,
                      color: AppTheme.teal600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PresenceCountBox(
                      label: 'Sakit',
                      count: totalSakit,
                      color: AppTheme.amber500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PresenceCountBox(
                      label: 'Alpa',
                      count: totalAlpa,
                      color: AppTheme.rose500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _PresenceFilterChip(
                label: 'Semua ($totalAll)',
                selected: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              const SizedBox(width: 6),
              _PresenceFilterChip(
                label: 'Hadir',
                selected: _filter == 'hadir',
                onTap: () => setState(() => _filter = 'hadir'),
              ),
              const SizedBox(width: 6),
              _PresenceFilterChip(
                label: 'Izin',
                selected: _filter == 'izin',
                onTap: () => setState(() => _filter = 'izin'),
              ),
              const SizedBox(width: 6),
              _PresenceFilterChip(
                label: 'Sakit',
                selected: _filter == 'sakit',
                onTap: () => setState(() => _filter = 'sakit'),
              ),
              const SizedBox(width: 6),
              _PresenceFilterChip(
                label: 'Alpa',
                selected: _filter == 'alpa',
                onTap: () => setState(() => _filter = 'alpa'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Kartu 2: Daftar Riwayat Presensi
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardHeader(
                icon: Icons.history_rounded,
                iconColor: AppTheme.teal600,
                title: 'Riwayat Kehadiran KBM',
              ),
              const SizedBox(height: 12),
              if (isLoading && presenceList.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.teal600,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Memuat data presensi dari Tarbiyah...',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.slate500,
                        ),
                      ),
                    ],
                  ),
                )
              else if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    presenceList.isEmpty
                        ? 'Belum ada catatan presensi siswa di Tarbiyah.'
                        : 'Tidak ada catatan presensi untuk filter ini.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slate500,
                    ),
                  ),
                )
              else
                ...filtered.map((item) {
                  final color = _statusColor(item.status);
                  final statusText = item.status.toUpperCase();
                  final timeStr = (item.startTime != null &&
                          item.startTime!.isNotEmpty)
                      ? ' • ${item.startTime!.substring(0, item.startTime!.length >= 5 ? 5 : item.startTime!.length)}'
                      : '';
                  final subParts = [
                    if (item.classGroupName != null &&
                        item.classGroupName!.isNotEmpty)
                      item.classGroupName!,
                    if (item.teacherName != null &&
                        item.teacherName!.isNotEmpty)
                      item.teacherName!,
                  ];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppTheme.slate50,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.slate200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                (item.studyName != null &&
                                        item.studyName!.isNotEmpty)
                                    ? item.studyName!
                                    : 'Pertemuan KBM',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slate900,
                                ),
                              ),
                            ),
                            _StatusBadge(
                              label: statusText,
                              bgColor: color.withValues(alpha: 0.12),
                              textColor: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_formatDate(item.date)}$timeStr',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.slate600,
                          ),
                        ),
                        if (subParts.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              subParts.join(' • '),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.slate500,
                              ),
                            ),
                          ),
                        if (item.topic != null && item.topic!.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              'Materi: ${item.topic}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.slate600,
                              ),
                            ),
                          ),
                        if (item.notes != null && item.notes!.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Catatan: ${item.notes}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color: AppTheme.slate500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresenceCountBox extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _PresenceCountBox({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PresenceFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PresenceFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.teal600 : Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected ? AppTheme.teal600 : AppTheme.slate200,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.slate600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel Keuangan: Saldo Rekening, Tagihan/Tunggakan, dan Mutasi Terakhir
class StudentKeuanganPanel extends StatelessWidget {
  final Student student;
  final FinanceProvider financeProvider;

  const StudentKeuanganPanel({
    super.key,
    required this.student,
    required this.financeProvider,
  });

  static final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  Widget build(BuildContext context) {
    final account = financeProvider.getAccountFor(
          nis: student.nis,
          studentId: student.id,
        ) ??
        financeProvider.currentAccount;
    final billSummary = financeProvider.billSummary;
    final now = DateTime.now();
    final minDate = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final movements = financeProvider.movements.where((m) {
      if (m.createdAt.isEmpty) return false;
      try {
        final dt = DateTime.parse(m.createdAt).toLocal();
        final day = DateTime(dt.year, dt.month, dt.day);
        return !day.isBefore(minDate);
      } catch (_) {
        return false;
      }
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu 1: Saldo & Rekening Santri
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardHeader(
                icon: Icons.account_balance_wallet_rounded,
                iconColor: AppTheme.amber500,
                title: 'Saldo & Rekening Santri',
                trailing: account != null
                    ? _StatusBadge(
                        label: account.status.toUpperCase(),
                        bgColor: AppTheme.emerald50,
                        textColor: AppTheme.emerald700,
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              if (financeProvider.isLoadingAccount && account == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.amber500,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Memuat saldo rekening santri...',
                        style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                      ),
                    ],
                  ),
                )
              else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppTheme.emerald800, AppTheme.emerald600],
                    ),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Saldo Tersedia',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _currencyFormat.format(account?.balance ?? 0),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.numbers_rounded,
                  label: 'No. Rekening',
                  value: (account != null && account.accountNumber.isNotEmpty)
                      ? account.accountNumber
                      : student.nis,
                ),
                const SizedBox(height: 8),
                _InfoRow(
                  icon: Icons.verified_outlined,
                  label: 'Akad / Produk',
                  value: account?.productName ??
                      account?.akadType.toUpperCase() ??
                      '-',
                ),
                if (account?.dailyWithdrawalLimit != null) ...[
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.speed_rounded,
                    label: 'Limit Tarik Harian',
                    value: _currencyFormat.format(account!.dailyWithdrawalLimit!),
                  ),
                ],
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _FinanceShortcutButton(
                      icon: Icons.add_circle_outline_rounded,
                      label: 'Top-Up',
                      color: AppTheme.emerald600,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TopUpScreen(student: student),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _FinanceShortcutButton(
                      icon: Icons.receipt_long_rounded,
                      label: 'Tagihan',
                      color: AppTheme.amber500,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BillsScreen(student: student),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _FinanceShortcutButton(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Mutasi',
                      color: AppTheme.teal600,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                MutationScreen(student: student),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kartu 2: Ringkasan Tagihan & Tunggakan
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardHeader(
                icon: Icons.receipt_long_rounded,
                iconColor: AppTheme.amber500,
                title: 'Tagihan & Tunggakan',
                trailing: billSummary != null
                    ? _StatusBadge(
                        label: billSummary.hasArrears ? 'Ada Tunggakan' : 'Lunas',
                        bgColor: billSummary.hasArrears
                            ? AppTheme.rose500.withValues(alpha: 0.12)
                            : AppTheme.emerald50,
                        textColor: billSummary.hasArrears
                            ? AppTheme.rose500
                            : AppTheme.emerald700,
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              if (financeProvider.isLoadingBills && billSummary == null)
                const Text(
                  'Memuat rincian tagihan...',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                )
              else if (billSummary == null)
                const Text(
                  'Belum ada data tagihan tersedia.',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                )
              else ...[
                _InfoRow(
                  icon: Icons.warning_amber_rounded,
                  label: 'Total Tunggakan',
                  value: _currencyFormat.format(billSummary.totalArrears),
                ),
                const SizedBox(height: 8),
                _InfoRow(
                  icon: Icons.payments_outlined,
                  label: 'Belum Dibayar',
                  value: _currencyFormat.format(billSummary.totalUnpaidAll),
                ),
                if (billSummary.bills.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppTheme.slate100),
                  const SizedBox(height: 10),
                  ...billSummary.bills.take(3).map(
                        (bill) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.slate50,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: AppTheme.slate200),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  bill.period.isNotEmpty
                                      ? 'Periode ${bill.period}'
                                      : 'Tagihan',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.slate800,
                                  ),
                                ),
                              ),
                              Text(
                                _currencyFormat.format(
                                  bill.isPaid ? bill.amount : bill.remaining,
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slate900,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _StatusBadge(
                                label: bill.isPaid
                                    ? 'Lunas'
                                    : (bill.isOverdue ? 'Terlambat' : 'Belum'),
                                bgColor: bill.isPaid
                                    ? AppTheme.emerald50
                                    : (bill.isOverdue
                                        ? AppTheme.rose500.withValues(alpha: 0.12)
                                        : AppTheme.amber500.withValues(alpha: 0.14)),
                                textColor: bill.isPaid
                                    ? AppTheme.emerald700
                                    : (bill.isOverdue
                                        ? AppTheme.rose500
                                        : AppTheme.amber500),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kartu 3: Mutasi Terakhir
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardHeader(
                icon: Icons.swap_horiz_rounded,
                iconColor: AppTheme.teal600,
                title: 'Mutasi Rekening Terakhir',
              ),
              const SizedBox(height: 12),
              if (financeProvider.isLoadingMovements && movements.isEmpty)
                const Text(
                  'Memuat riwayat mutasi...',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                )
              else if (movements.isEmpty)
                const Text(
                  'Belum ada transaksi mutasi rekening.',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                )
              else
                ...movements.take(5).map((m) {
                  final isCredit = m.isCredit;
                  final accent = isCredit ? AppTheme.emerald600 : AppTheme.rose500;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.slate50,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.slate200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isCredit
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          size: 16,
                          color: accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (m.description != null &&
                                        m.description!.isNotEmpty)
                                    ? m.description!
                                    : (isCredit ? 'Dana Masuk' : 'Dana Keluar'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.slate800,
                                ),
                              ),
                              if (m.createdAt.isNotEmpty)
                                Text(
                                  m.createdAt,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.slate500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${isCredit ? '+' : '-'}${_currencyFormat.format(m.amount)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

/// Panel Kamtib: Ringkasan & Riwayat Perizinan serta Pelanggaran Santri
class StudentKamtibPanel extends StatelessWidget {
  final KesantrianProvider kesantrianProvider;

  const StudentKamtibPanel({
    super.key,
    required this.kesantrianProvider,
  });

  String _leaveStatusLabel(StudentLeaveItem item) {
    if (item.isApproved) return 'Disetujui';
    if (item.isCompleted) return 'Kembali';
    if (item.isRejected) return 'Ditolak';
    if (item.isOverdue) return 'Terlambat';
    return 'Menunggu';
  }

  Color _leaveStatusColor(StudentLeaveItem item) {
    if (item.isApproved) return AppTheme.emerald600;
    if (item.isCompleted) return AppTheme.teal600;
    if (item.isRejected || item.isOverdue) return AppTheme.rose500;
    return AppTheme.amber500;
  }

  @override
  Widget build(BuildContext context) {
    final leaveReport = kesantrianProvider.leaveReport;
    final violationReport = kesantrianProvider.violationReport;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ringkasan 2 Kartu Statistik
        Row(
          children: [
            Expanded(
              child: _StatSummaryCard(
                icon: Icons.event_note_rounded,
                color: AppTheme.teal600,
                title: 'Total Izin',
                value: '${leaveReport?.totalLeaves ?? 0}',
                subtitle:
                    'Disetujui: ${leaveReport?.approvedLeaves ?? 0} • Terlambat: ${leaveReport?.overdueLeaves ?? 0}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatSummaryCard(
                icon: Icons.shield_rounded,
                color: AppTheme.rose500,
                title: 'Pelanggaran',
                value: '${violationReport?.totalViolations ?? 0}',
                subtitle:
                    'Total Poin: ${violationReport?.totalPoints ?? 0} • Proses: ${violationReport?.processedCount ?? 0}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Kartu Riwayat Perizinan
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardHeader(
                icon: Icons.flight_takeoff_rounded,
                iconColor: AppTheme.teal600,
                title: 'Riwayat Perizinan Terbaru',
              ),
              const SizedBox(height: 12),
              if (kesantrianProvider.isLoadingLeaves && leaveReport == null)
                const Text(
                  'Memuat riwayat perizinan...',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                )
              else if (leaveReport == null || leaveReport.leaves.isEmpty)
                const Text(
                  'Belum ada catatan perizinan untuk santri ini.',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                )
              else
                ...leaveReport.leaves.take(5).map((item) {
                  final badgeColor = _leaveStatusColor(item);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.slate50,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.slate200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.typeName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slate900,
                                ),
                              ),
                            ),
                            _StatusBadge(
                              label: _leaveStatusLabel(item),
                              bgColor: badgeColor.withValues(alpha: 0.12),
                              textColor: badgeColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.startDate} s/d ${item.endDate} (${item.durationDays} hari)',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.slate600,
                          ),
                        ),
                        if ((item.destination != null &&
                                item.destination!.isNotEmpty) ||
                            item.reason.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              item.destination != null &&
                                      item.destination!.isNotEmpty
                                  ? 'Tujuan: ${item.destination} • ${item.reason}'
                                  : item.reason,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.slate500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LeaveScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                  label: const Text('Kelola / Ajukan Izin'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.teal600,
                    side: const BorderSide(color: AppTheme.teal600),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kartu Riwayat Pelanggaran & Kedisiplinan
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardHeader(
                icon: Icons.gavel_rounded,
                iconColor: AppTheme.rose500,
                title: 'Catatan Kedisiplinan & Takzir',
              ),
              const SizedBox(height: 12),
              if (kesantrianProvider.isLoadingViolations &&
                  violationReport == null)
                const Text(
                  'Memuat data kedisiplinan...',
                  style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                )
              else if (violationReport == null ||
                  violationReport.violations.isEmpty)
                const Text(
                  'Alhamdulillah, belum ada catatan pelanggaran.',
                  style: TextStyle(fontSize: 12, color: AppTheme.emerald700),
                )
              else
                ...violationReport.violations.take(5).map((v) {
                  final statusColor =
                      v.isProcessed ? AppTheme.emerald600 : AppTheme.amber500;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.slate50,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: AppTheme.slate200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                v.title,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slate900,
                                ),
                              ),
                            ),
                            _StatusBadge(
                              label: '${v.point} Poin',
                              bgColor: AppTheme.rose500.withValues(alpha: 0.12),
                              textColor: AppTheme.rose500,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${v.categoryName} • ${v.violationDate}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.slate600,
                                ),
                              ),
                            ),
                            Text(
                              v.isProcessed ? 'Ditindaklanjuti' : 'Menunggu',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                        if (v.sanctionName != null &&
                            v.sanctionName!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              'Sanksi / Takzir: ${v.sanctionName}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.slate500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ViolationScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shield_outlined, size: 18),
                  label: const Text('Lihat Semua Catatan Kamtib'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.rose500,
                    side: const BorderSide(color: AppTheme.rose500),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;

  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _CardHeader extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget? trailing;

  const _CardHeader({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppTheme.slate900,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppTheme.slate400),
        const SizedBox(width: 10),
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.slate500),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.slate800,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _StatusBadge({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class _InitialBox extends StatelessWidget {
  final String name;
  final double size;

  const _InitialBox({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'S',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size,
        ),
      ),
    );
  }
}

class _FinanceShortcutButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _FinanceShortcutButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatSummaryCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String subtitle;

  const _StatSummaryCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.slate600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: AppTheme.slate500),
          ),
        ],
      ),
    );
  }
}
