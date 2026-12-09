import 'package:flutter/foundation.dart';

import '../data/app_repository.dart';
import '../models/application.dart';
import '../models/internship.dart';
import '../models/resume.dart';
import '../models/student_profile.dart';

class ApplicationProvider extends ChangeNotifier {
  final AppRepository _repo;

  ApplicationProvider(this._repo);

  List<Application> _studentApps = [];
  List<Application> _companyApps = [];
  bool _loading = false;
  String? _error;

  List<Application> get studentApps => _studentApps;
  List<Application> get companyApps => _companyApps;
  bool get loading => _loading;
  String? get error => _error;

  bool hasApplied(String internshipId) =>
      _studentApps.any((a) => a.internshipId == internshipId);

  int studentCount(ApplicationStatus status) =>
      _studentApps.where((a) => a.status == status).length;

  int companyCount(ApplicationStatus status) =>
      _companyApps.where((a) => a.status == status).length;

  List<Application> forListing(String internshipId) =>
      _companyApps.where((a) => a.internshipId == internshipId).toList();

  Future<void> loadForStudent(String studentId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _studentApps = await _repo.getStudentApplications(studentId);
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not load applications. Please try again.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadForCompany(String companyId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _companyApps = await _repo.getCompanyApplications(companyId);
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not load applicants. Please try again.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> submit({
    required Internship internship,
    required StudentProfile student,
    required Resume resume,
  }) async {
    try {
      final app = await _repo.submitApplication(
        internship: internship,
        student: student,
        resume: resume,
      );
      _studentApps = [app, ..._studentApps];
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not submit application. Please try again.';
    }
  }

  Future<String?> updateStatus(
    String applicationId,
    ApplicationStatus status,
  ) async {
    try {
      final updated = await _repo.updateApplicationStatus(applicationId, status);
      _companyApps = [
        for (final a in _companyApps) a.id == updated.id ? updated : a,
      ];
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not update application status. Please try again.';
    }
  }

  Application? companyAppById(String id) {
    for (final a in _companyApps) {
      if (a.id == id) return a;
    }
    return null;
  }

  void clear() {
    _studentApps = [];
    _companyApps = [];
    _error = null;
    notifyListeners();
  }
}
