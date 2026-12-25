import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/finance.dart';
import '../../models/santri.dart';
import '../../providers/finance_provider.dart';
import '../../providers/student_provider.dart';

/// Halaman Riwayat Mutasi Rekening Santri
/// Menampilkan riwayat maksimal 7 hari terakhir dengan filter rentang tanggal.
class MutationScreen extends StatefulWidget {
  final Student? student;
  final DateTime? initialNow;

  const MutationScreen({
    super.key,
    this.student,
    this.initialNow,
  });

  @override
  State<MutationScreen> createState() => _MutationScreenState();
}

class _MutationScreenState extends State<MutationScreen> {
  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static const List<String> _fallbackMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String _filter = 'all'; // all | credit | debit
  late DateTime _today;
  late DateTime _minAllowedDate;
  late DateTime _startDate;
  late DateTime _endDate;
  String _selectedPreset = '7d'; // 7d | 3d | 1d | custom

  @override
  void initState() {
    super.initState();
    final now = widget.initialNow ?? DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _minAllowedDate = _today.subtract(const Duration(days: 6));
    _startDate = _minAllowedDate;
    _endDate = _today;

    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Student? get _targetStudent =>
      widget.student ?? context.read<StudentProvider>().activeStudent;

  void _load() {
    final student = _targetStudent;
    if (student != null && student.nis.isNotEmpty) {
      context.read<FinanceProvider>().fetchMovements(
            student.nis,
            startDate: _startDate,
            endDate: _endDate,
          );
    }
  }

  void _applyPreset(String preset) {
    setState(() {
      _selectedPreset = preset;
      _endDate = _today;
      switch (preset) {
        case '1d':
          _startDate = _today;
          break;
        case '3d':
          _startDate = _today.subtract(const Duration(days: 2));
          break;
        default:
          _startDate = _minAllowedDate;
      }
    });
    _load();
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: _minAllowedDate,
      lastDate: _today,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      helpText: 'Pilih Rentang (Maks. 7 Hari Terakhir)',
      saveText: 'Terapkan',
      cancelText: 'Batal',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppTheme.emerald600,
                onPrimary: Colors.white,
              ),
        ),
        child: child!,
      ),
    );

    if (picked == null || !mounted) return;

    final start = DateTime(
      picked.start.year,
      picked.start.month,
      picked.start.day,
    );
    final end = DateTime(picked.end.year, picked.end.month, picked.end.day);

    setState(() {
      _startDate = start.isBefore(_minAllowedDate) ? _minAllowedDate : start;
      _endDate = end.isAfter(_today) ? _today : end;
      if (_startDate == _today && _endDate == _today) {
        _selectedPreset = '1d';
      } else if (_startDate == _today.subtract(const Duration(days: 2)) &&
          _endDate == _today) {
        _selectedPreset = '3d';
      } else if (_startDate == _minAllowedDate && _endDate == _today) {
        _selectedPreset = '7d';
      } else {
        _selectedPreset = 'custom';
      }
    });
    _load();
  }

  String _formatShortDate(DateTime dt, {bool withYear = false}) {
    try {
      return DateFormat(
        withYear ? 'dd MMM yyyy' : 'dd MMM',
        'id_ID',
      ).format(dt);
    } catch (_) {
      final d = dt.day.toString().padLeft(2, '0');
      final m = _fallbackMonths[(dt.month - 1).clamp(0, 11)];
      return withYear ? '$d $m ${dt.year}' : '$d $m';
    }
  }

  String get _rangeLabel {
    if (_startDate == _endDate) {
      return _formatShortDate(_startDate, withYear: true);
    }
    final sameYear = _startDate.year == _endDate.year;
    return '${_formatShortDate(_startDate, withYear: !sameYear)} – '
        '${_formatShortDate(_endDate, withYear: true)}';
  }

  bool _isWithinRange(AccountMovementItem item) {
    if (item.createdAt.isEmpty) return false;
    try {
      final dt = DateTime.parse(item.createdAt).toLocal();
      final day = DateTime(dt.year, dt.month, dt.day);
      if (day.isBefore(_minAllowedDate) || day.isAfter(_today)) {
        return false;
      }
      if (day.isBefore(_startDate) || day.isAfter(_endDate)) {
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final financeProvider = context.watch<FinanceProvider>();
    final movements = financeProvider.movements;

    final filtered = movements.where((m) {
      if (!_isWithinRange(m)) return false;
      if (_filter == 'credit') return m.isCredit;
      if (_filter == 'debit') return m.isDebit;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Riwayat Mutasi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Segarkan',
            onPressed: _load,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _load(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter Rentang Tanggal (dibatasi maksimal 7 hari terakhir)
              Container(
                padding: const EdgeInsets.all(12),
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
                          Icons.date_range_rounded,
                          size: 18,
                          color: AppTheme.emerald700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Rentang Tanggal',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.slate500,
                                ),
                              ),
                              Text(
                                _rangeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.slate900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _pickDateRange,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.emerald700,
                            side: const BorderSide(color: AppTheme.emerald400),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 32),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: const Text(
                            'Pilih Tanggal',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: '7 Hari Terakhir',
                            selected: _selectedPreset == '7d',
                            onTap: () => _applyPreset('7d'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: '3 Hari Terakhir',
                            selected: _selectedPreset == '3d',
                            onTap: () => _applyPreset('3d'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Hari Ini',
                            selected: _selectedPreset == '1d',
                            onTap: () => _applyPreset('1d'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: AppTheme.slate400,
                        ),
                        SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Riwayat mutasi hanya ditampilkan untuk 7 hari terakhir.',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.slate500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Filter Chips Jenis Mutasi
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'Semua',
                      selected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Dana Masuk (+)',
                      selected: _filter == 'credit',
                      onTap: () => setState(() => _filter = 'credit'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Dana Keluar (-)',
                      selected: _filter == 'debit',
                      onTap: () => setState(() => _filter = 'debit'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (financeProvider.isLoadingMovements)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (filtered.isEmpty)
                _buildEmptyState()
              else
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.slate200),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, index) => const Divider(
                      height: 1,
                      color: AppTheme.slate100,
                    ),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _buildMovementTile(item);
                    },
                  ),
                ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.slate100,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 36,
              color: AppTheme.slate500,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum Ada Mutasi',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.slate800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tidak ada riwayat mutasi dalam rentang tanggal (maks. 7 hari terakhir) yang dipilih.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.slate400, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildMovementTile(AccountMovementItem item) {
    final isCredit = item.isCredit;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor:
                isCredit ? AppTheme.emerald50 : const Color(0xFFFFF1F2),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: isCredit ? AppTheme.emerald600 : AppTheme.rose500,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description?.isNotEmpty == true
                      ? item.description!
                      : (isCredit ? 'Setoran Tabungan' : 'Penarikan / Transaksi'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.slate900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDate(item.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.slate400,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Text(
                        'Saldo Awal: ${_currencyFormat.format(item.balanceBefore)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.slate500,
                        ),
                      ),
                      const Text(
                        ' \u2192 ',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppTheme.slate400,
                        ),
                      ),
                      Text(
                        'Akhir: ${_currencyFormat.format(item.balanceAfter)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.slate700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isCredit ? "+" : "-"} ${_currencyFormat.format(item.amount)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isCredit ? AppTheme.emerald600 : AppTheme.rose500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String isoString) {
    if (isoString.isEmpty) return '-';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt);
    } catch (_) {
      return isoString;
    }
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.emerald600 : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? AppTheme.emerald600 : AppTheme.slate200,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.slate600,
          ),
        ),
      ),
    );
  }
}
