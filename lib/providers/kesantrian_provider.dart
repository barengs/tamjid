import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/api/api_endpoints.dart';
import '../core/api/dio_client.dart';
import '../models/kesantrian.dart';

/// Provider untuk mengelola state data kesantrian & akademik santri:
/// - Riwayat pelanggaran / kedisiplinan (Kamtib)
/// - Riwayat & pengajuan izin santri (Surat Izin format hijriah)
/// - Tipe izin yang tersedia
/// - Riwayat presensi (kehadiran)
/// - Info asrama & kamar santri
class KesantrianProvider extends ChangeNotifier {
  final Dio _dio = DioClient().dio;

  bool _isLoadingViolations = false;
  bool _isLoadingLeaves = false;
  bool _isLoadingLeaveTypes = false;
  bool _isLoadingPresence = false;
  bool _isLoadingEducation = false;
  bool _isSubmittingLeave = false;

  ViolationReportSummary? _violationReport;
  LeaveReportSummary? _leaveReport;
  List<LeaveTypeItem> _leaveTypes = [];
  List<StudentPresenceItem> _presenceList = [];
  HostelRoomInfo? _hostelInfo;
  StudentEducationHistory? _educationHistory;

  final Map<int, ViolationReportSummary> _violationsByStudent = {};
  final Map<int, LeaveReportSummary> _leavesByStudent = {};
  final Map<int, List<StudentPresenceItem>> _presencesByStudent = {};
  final Map<int, HostelRoomInfo> _hostelInfoByStudent = {};
  final Map<int, StudentEducationHistory> _educationHistoryByStudent = {};

  String? _errorMessage;

  // Getters
  bool get isLoadingViolations => _isLoadingViolations;
  bool get isLoadingLeaves => _isLoadingLeaves;
  bool get isLoadingLeaveTypes => _isLoadingLeaveTypes;
  bool get isLoadingPresence => _isLoadingPresence;
  bool get isLoadingEducation => _isLoadingEducation;
  bool get isSubmittingLeave => _isSubmittingLeave;

  ViolationReportSummary? get violationReport => _violationReport;
  LeaveReportSummary? get leaveReport => _leaveReport;
  List<LeaveTypeItem> get leaveTypes => _leaveTypes;
  List<StudentPresenceItem> get presenceList => _presenceList;
  HostelRoomInfo? get hostelInfo => _hostelInfo;
  StudentEducationHistory? get educationHistory => _educationHistory;
  String? get errorMessage => _errorMessage;

  /// Muat state aktif dari cache lokal tanpa request jaringan jika tersedia
  void selectStudentFromCache(int studentId) {
    if (studentId <= 0) return;
    _violationReport = _violationsByStudent[studentId];
    _leaveReport = _leavesByStudent[studentId];
    _presenceList = _presencesByStudent[studentId] ?? [];
    _hostelInfo = _hostelInfoByStudent[studentId];
    _educationHistory = _educationHistoryByStudent[studentId];
    notifyListeners();
  }

  /// Ambil laporan pelanggaran santri berdasarkan student ID smpt
  Future<bool> fetchViolations(int studentId, {bool force = false}) async {
    if (studentId <= 0) return false;
    if (!force && _violationsByStudent.containsKey(studentId)) {
      _violationReport = _violationsByStudent[studentId];
      notifyListeners();
      return true;
    }

    _isLoadingViolations = true;
    notifyListeners();

    try {
      final url =
          ApiEndpoints.smpStudentViolations.replaceAll('{id}', studentId.toString());
      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data != null) {
        final report = ViolationReportSummary.fromJson(
          response.data['data'] as Map<String, dynamic>,
        );
        _violationsByStudent[studentId] = report;
        _violationReport = report;
        _isLoadingViolations = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Error fetchViolations: $e');
    }

    _isLoadingViolations = false;
    notifyListeners();
    return false;
  }

  /// Ambil riwayat izin santri berdasarkan student ID smpt
  Future<bool> fetchLeaves(int studentId, {bool force = false}) async {
    if (studentId <= 0) return false;
    if (!force && _leavesByStudent.containsKey(studentId)) {
      _leaveReport = _leavesByStudent[studentId];
      notifyListeners();
      return true;
    }

    _isLoadingLeaves = true;
    notifyListeners();

    try {
      final url =
          ApiEndpoints.smpStudentLeaves.replaceAll('{id}', studentId.toString());
      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data != null) {
        final report = LeaveReportSummary.fromJson(
          response.data['data'] as Map<String, dynamic>,
        );
        _leavesByStudent[studentId] = report;
        _leaveReport = report;
        _isLoadingLeaves = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Error fetchLeaves: $e');
    }

    _isLoadingLeaves = false;
    notifyListeners();
    return false;
  }

  /// Ambil daftar tipe izin yang tersedia
  Future<bool> fetchLeaveTypes() async {
    if (_leaveTypes.isNotEmpty) return true;
    _isLoadingLeaveTypes = true;
    notifyListeners();

    try {
      final response = await _dio.get(ApiEndpoints.smpLeaveTypes);

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        final list = (data is Map && data['data'] is List)
            ? data['data'] as List
            : (data is List ? data : (response.data is List ? response.data as List : []));

        _leaveTypes = list
            .map((item) => LeaveTypeItem.fromJson(item as Map<String, dynamic>))
            .toList();
        _isLoadingLeaveTypes = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Error fetchLeaveTypes: $e');
    }

    _isLoadingLeaveTypes = false;
    notifyListeners();
    return false;
  }

  /// Kirim pengajuan izin baru untuk santri
  Future<({bool success, String message})> submitLeaveRequest({
    required int studentId,
    required int leaveTypeId,
    required String startDate,
    required String endDate,
    required String reason,
    String? destination,
    String? contactPerson,
    String? contactPhone,
    String? notes,
  }) async {
    _isSubmittingLeave = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final payload = <String, dynamic>{
        'student_id': studentId,
        'leave_type_id': leaveTypeId,
        'start_date': startDate,
        'end_date': endDate,
        'reason': reason,
      };
      if (destination != null && destination.isNotEmpty) payload['destination'] = destination;
      if (contactPerson != null && contactPerson.isNotEmpty) payload['contact_person'] = contactPerson;
      if (contactPhone != null && contactPhone.isNotEmpty) payload['contact_phone'] = contactPhone;
      if (notes != null && notes.isNotEmpty) payload['notes'] = notes;

      final response = await _dio.post(
        ApiEndpoints.smpCreateLeave,
        data: payload,
      );

      _isSubmittingLeave = false;

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Refresh riwayat izin setelah submit
        fetchLeaves(studentId, force: true);
        return (
          success: true,
          message: response.data['message']?.toString() ??
              'Pengajuan izin berhasil dikirim. Menunggu persetujuan pembina.',
        );
      } else {
        final msg = response.data['message']?.toString() ?? 'Gagal mengirim pengajuan izin.';
        _errorMessage = msg;
        notifyListeners();
        return (success: false, message: msg);
      }
    } catch (e) {
      _isSubmittingLeave = false;
      final msg = _extractErrorMessage(e);
      _errorMessage = msg;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  /// Ambil riwayat presensi santri dari Tarbiyah via endpoint proxy SMPT
  Future<bool> fetchPresences(int studentId, {bool force = false}) async {
    if (studentId <= 0) return false;
    if (!force && _presencesByStudent.containsKey(studentId)) {
      _presenceList = _presencesByStudent[studentId]!;
      notifyListeners();
      return true;
    }

    _isLoadingPresence = true;
    notifyListeners();

    try {
      final url = ApiEndpoints.smpStudentPresences
          .replaceAll('{id}', studentId.toString());
      final response = await _dio.get(
        url,
        queryParameters: {
          'per_page': 50,
          if (force) 'force': 1,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        final list = (data is Map && data['presences'] is List)
            ? data['presences'] as List
            : (data is Map && data['data'] is List)
                ? data['data'] as List
                : (data is List ? data : []);

        final parsed = list
            .whereType<Map<String, dynamic>>()
            .map(StudentPresenceItem.fromJson)
            .toList();
        _presencesByStudent[studentId] = parsed;
        _presenceList = parsed;
        _isLoadingPresence = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Error fetchPresences: $e');
    }

    _isLoadingPresence = false;
    notifyListeners();
    return false;
  }

  /// Ambil detail info asrama & kamar santri dari endpoint student detail
  Future<bool> fetchHostelInfo(int studentId, {bool force = false}) async {
    if (studentId <= 0) return false;
    if (!force && _hostelInfoByStudent.containsKey(studentId)) {
      _hostelInfo = _hostelInfoByStudent[studentId];
      notifyListeners();
      return true;
    }

    // Reset jika sebelumnya memuat data santri lain agar tidak menampilkan kelas santri lama
    if (_hostelInfo != null && _hostelInfo!.studentId != null && _hostelInfo!.studentId != studentId) {
      _hostelInfo = null;
      notifyListeners();
    }

    try {
      final url =
          ApiEndpoints.smpStudentDetail.replaceAll('{id}', studentId.toString());
      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data != null) {
        final raw = response.data;
        Map<String, dynamic>? dataNode;
        if (raw is Map<String, dynamic>) {
          if (raw['data'] is Map<String, dynamic>) {
            final inner = raw['data'] as Map<String, dynamic>;
            dataNode = (inner['data'] is Map<String, dynamic>)
                ? inner['data'] as Map<String, dynamic>
                : inner;
          } else {
            dataNode = raw;
          }
        }
        if (dataNode != null) {
          final info = HostelRoomInfo.fromJson(dataNode);
          _hostelInfoByStudent[studentId] = info;
          _hostelInfo = info;
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('Error fetchHostelInfo: $e');
    }

    return false;
  }

  /// Ambil riwayat pendidikan & rapor santri dari Tarbiyah (via api-tamjid)
  Future<bool> fetchEducationHistory(int studentId, {bool force = false}) async {
    if (studentId <= 0) return false;
    if (!force && _educationHistoryByStudent.containsKey(studentId)) {
      _educationHistory = _educationHistoryByStudent[studentId];
      notifyListeners();
      return true;
    }

    if (_educationHistory != null &&
        _educationHistory!.studentId != null &&
        _educationHistory!.studentId != studentId) {
      _educationHistory = null;
    }

    _isLoadingEducation = true;
    notifyListeners();

    try {
      final url = ApiEndpoints.smpStudentEducationHistory
          .replaceAll('{id}', studentId.toString());
      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data != null) {
        final raw = response.data;
        final dataNode = (raw is Map<String, dynamic> && raw['data'] is Map<String, dynamic>)
            ? raw['data'] as Map<String, dynamic>
            : null;
        if (dataNode != null) {
          final parsed = StudentEducationHistory.fromJson(
            dataNode,
            studentId: studentId,
          );
          _educationHistoryByStudent[studentId] = parsed;
          _educationHistory = parsed;
          _isLoadingEducation = false;
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('Error fetchEducationHistory: $e');
    }

    _isLoadingEducation = false;
    notifyListeners();
    return false;
  }

  /// Refresh seluruh data kesantrian santri secara bersamaan
  Future<void> refreshAll(int studentId, {bool force = false}) async {
    if (studentId <= 0) return;
    await Future.wait([
      fetchViolations(studentId, force: force),
      fetchLeaves(studentId, force: force),
      fetchPresences(studentId, force: force),
      fetchHostelInfo(studentId, force: force),
      fetchEducationHistory(studentId, force: force),
      if (_leaveTypes.isEmpty) fetchLeaveTypes(),
    ]);
  }

  /// Reset state ketika santri berganti atau logout
  void reset() {
    _violationReport = null;
    _leaveReport = null;
    _leaveTypes = [];
    _presenceList = [];
    _hostelInfo = null;
    _educationHistory = null;
    _violationsByStudent.clear();
    _leavesByStudent.clear();
    _presencesByStudent.clear();
    _hostelInfoByStudent.clear();
    _educationHistoryByStudent.clear();
    _errorMessage = null;
    notifyListeners();
  }

  String _extractErrorMessage(dynamic error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        if (data['message'] != null) return data['message'].toString();
        if (data['error'] != null) return data['error'].toString();
        // Ambil error validasi pertama jika ada
        if (data['errors'] is Map) {
          final errors = data['errors'] as Map;
          for (final entry in errors.entries) {
            final val = entry.value;
            if (val is List && val.isNotEmpty) {
              return '${entry.key}: ${val.first}';
            }
          }
        }
      }
      return error.message ?? 'Terjadi kesalahan jaringan';
    }
    return error.toString();
  }
}
