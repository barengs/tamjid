import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/santri.dart';
import '../../providers/finance_provider.dart';
import '../../providers/kesantrian_provider.dart';
import '../../providers/student_provider.dart';
import '../../widgets/student_card_qr.dart';
import '../../widgets/student_info_panels.dart';

/// Halaman detail dan daftar santri milik wali
class StudentDetailScreen extends StatefulWidget {
  final ValueNotifier<StudentQuickTab>? tabNotifier;

  const StudentDetailScreen({super.key, this.tabNotifier});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  int? _lastFetchedStudentId;
  late StudentQuickTab _selectedTab;

  void _handleExternalTabChange() {
    final nextTab = widget.tabNotifier?.value;
    if (nextTab != null && nextTab != _selectedTab && mounted) {
      setState(() => _selectedTab = nextTab);
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.tabNotifier?.value ?? StudentQuickTab.kepesantrenan;
    widget.tabNotifier?.addListener(_handleExternalTabChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final activeStudent = context.read<StudentProvider>().activeStudent;
      if (activeStudent != null && activeStudent.id > 0) {
        _loadAllStudentData(activeStudent);
      }
    });
  }

  @override
  void didUpdateWidget(covariant StudentDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabNotifier != widget.tabNotifier) {
      oldWidget.tabNotifier?.removeListener(_handleExternalTabChange);
      widget.tabNotifier?.addListener(_handleExternalTabChange);
      if (widget.tabNotifier != null) {
        _selectedTab = widget.tabNotifier!.value;
      }
    }
  }

  @override
  void dispose() {
    widget.tabNotifier?.removeListener(_handleExternalTabChange);
    super.dispose();
  }

  Future<void> _loadAllStudentData(Student student, {bool force = false}) async {
    if (!mounted || student.id <= 0) return;
    if (!force && _lastFetchedStudentId == student.id) return;
    _lastFetchedStudentId = student.id;

    final kp = context.read<KesantrianProvider>();
    final fp = context.read<FinanceProvider>();
    if (!force) {
      kp.selectStudentFromCache(student.id);
    }
    await Future.wait([
      kp.fetchHostelInfo(student.id, force: force),
      kp.fetchEducationHistory(student.id, force: force),
      kp.fetchPresences(student.id, force: force),
      kp.fetchLeaves(student.id, force: force),
      kp.fetchViolations(student.id, force: force),
      fp.refreshAll(student.nis, studentId: student.id, force: force),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final studentProvider = context.watch<StudentProvider>();
    final kesantrianProvider = context.watch<KesantrianProvider>();
    final financeProvider = context.watch<FinanceProvider>();
    final students = studentProvider.students;
    final activeStudent = studentProvider.activeStudent;
    final eduInfo = kesantrianProvider.hostelInfo;
    final eduHistory = kesantrianProvider.educationHistory;
    final isLoadingEdu = kesantrianProvider.isLoadingEducation;

    // Sinkronkan seluruh data santri otomatis jika santri aktif berubah
    if (activeStudent != null &&
        activeStudent.id > 0 &&
        activeStudent.id != _lastFetchedStudentId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadAllStudentData(activeStudent);
        }
      });
    }

    final navTitle = (activeStudent != null && activeStudent.fullName.isNotEmpty)
        ? activeStudent.fullName
        : 'Anak Saya';

    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            Image.asset(
              'assets/logo.png',
              width: 34,
              height: 34,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                navTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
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
      body: students.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 64,
                      color: AppTheme.slate300,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Belum ada data santri terdaftar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.slate800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Hubungi pihak pesantren untuk menghubungkan data santri Anda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.slate500),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                if (activeStudent != null) {
                  await _loadAllStudentData(activeStudent, force: true);
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Kartu Santri (Model Swape Bertumpuk) pada bagian paling atas
                    StackedStudentCardsWidget(
                      students: students,
                      activeStudent: activeStudent,
                      cardSetting: studentProvider.cardSetting,
                      onSelect: (student) {
                        studentProvider.switchActiveStudent(student);
                        _loadAllStudentData(student);
                      },
                    ),

                    if (activeStudent != null) ...[
                      const SizedBox(height: 16),

                      // 2. Tombol Cepat: Kepesantrenan, Pendidikan, Presensi, Keuangan, Kamtib
                      StudentQuickActionBar(
                        selectedTab: _selectedTab,
                        onSelect: (tab) {
                          setState(() => _selectedTab = tab);
                          widget.tabNotifier?.value = tab;
                        },
                      ),
                      const SizedBox(height: 16),

                      // 3. Panel Informasi Lengkap sesuai Tombol Cepat yang Dipilih
                      switch (_selectedTab) {
                        StudentQuickTab.kepesantrenan =>
                          StudentKepesantrenanPanel(
                            student: activeStudent,
                            eduInfo: eduInfo,
                          ),
                        StudentQuickTab.pendidikan => StudentPendidikanPanel(
                            student: activeStudent,
                            eduInfo: eduInfo,
                            historyData: eduHistory,
                            isLoading: isLoadingEdu,
                            onOpenPresensi: () {
                              setState(
                                () => _selectedTab = StudentQuickTab.presensi,
                              );
                              widget.tabNotifier?.value =
                                  StudentQuickTab.presensi;
                            },
                          ),
                        StudentQuickTab.presensi => StudentPresensiPanel(
                            kesantrianProvider: kesantrianProvider,
                          ),
                        StudentQuickTab.keuangan => StudentKeuanganPanel(
                            student: activeStudent,
                            financeProvider: financeProvider,
                          ),
                        StudentQuickTab.kamtib => StudentKamtibPanel(
                            kesantrianProvider: kesantrianProvider,
                          ),
                      },
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}
