import 'package:flutter/foundation.dart';

import '../data/app_repository.dart';
import '../models/app_user.dart';
import '../models/company_profile.dart';
import '../models/resume.dart';
import '../models/student_profile.dart';
import '../models/subscription.dart';

class AuthProvider extends ChangeNotifier {
  final AppRepository _repo;

  AuthProvider(this._repo);

  AppUser? _user;
  StudentProfile? _student;
  CompanyProfile? _company;
  bool _busy = false;
  bool _restoring = true;

  AppUser? get user => _user;
  StudentProfile? get student => _student;
  CompanyProfile? get company => _company;
  bool get busy => _busy;

  /// True while checking for a saved session at app start.
  bool get restoring => _restoring;
  bool get isSignedIn => _user != null;
  bool get isStudent => _user?.role == UserRole.student;
  bool get isEmployer => _user?.role == UserRole.employer;

  String get displayName {
    if (isStudent) return _student?.fullName ?? '';
    if (isEmployer) return _company?.companyName ?? '';
    return '';
  }

  void _setBusy(bool v) {
    _busy = v;
    notifyListeners();
  }

  Future<void> _loadProfile(AppUser user) async {
    if (user.role == UserRole.student) {
      _student = await _repo.getStudentProfile(user.id);
    } else {
      _company = await _repo.getCompanyProfile(user.id);
    }
    _user = user;
  }

  /// Runs [action]; returns an error message, or null on success.
  Future<String?> _run(Future<void> Function() action) async {
    _setBusy(true);
    try {
      await action();
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _setBusy(false);
    }
  }

  /// Called once at startup: signs the user back in if a session exists.
  Future<void> restoreSession() async {
    try {
      final user = await _repo.currentUser();
      if (user != null) await _loadProfile(user);
    } catch (_) {
      _user = null;
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  /// Uploads a newly picked resume (no-op when already stored in `resumes/{id}`).
  Future<Resume> ensureResumeUploaded(Resume file) async {
    final id = _user?.id;
    if (id == null || file.isUploaded) return file;
    return _repo.uploadResume(id, file);
  }

  Future<String?> signIn(String email, String password) {
    return _run(() async {
      final user = await _repo.signIn(email, password);
      await _loadProfile(user);
    });
  }

  /// Sends a password reset email; returns an error message or null on success.
  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _repo.sendPasswordResetEmail(email);
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not send reset email. Please try again.';
    }
  }

  Future<String?> registerStudent({
    required String firstName,
    String middleName = '',
    required String lastName,
    String suffix = '',
    required String email,
    required String password,
    required String university,
    required String program,
    required int yearLevel,
  }) {
    return _run(() async {
      final user = await _repo.registerStudent(
        firstName: firstName,
        middleName: middleName,
        lastName: lastName,
        suffix: suffix,
        email: email,
        password: password,
        university: university,
        program: program,
        yearLevel: yearLevel,
      );
      await _loadProfile(user);
    });
  }

  Future<String?> registerCompany({
    required String companyName,
    required String email,
    required String password,
    required String description,
    required String city,
    String address = '',
    required String industry,
  }) {
    return _run(() async {
      final user = await _repo.registerCompany(
        companyName: companyName,
        email: email,
        password: password,
        description: description,
        city: city,
        address: address,
        industry: industry,
      );
      await _loadProfile(user);
    });
  }

  Future<String?> saveStudentProfile(StudentProfile profile) {
    return _run(() async {
      var toSave = profile;
      final resume = profile.defaultResume;
      if (resume != null && !resume.isUploaded) {
        final uploaded = await _repo.uploadResume(profile.userId, resume);
        toSave = profile.copyWith(
          defaultResumeId: uploaded.id,
          defaultResume: uploaded,
        );
      }
      _student = await _repo.saveStudentProfile(toSave);
    });
  }

  Future<String?> saveCompanyProfile(CompanyProfile profile) {
    return _run(() async {
      _company = await _repo.saveCompanyProfile(profile);
    });
  }

  Future<String?> upgradePlan(SubscriptionPlan plan) {
    return _run(() async {
      final id = _user?.id;
      if (id == null) return;
      _company = await _repo.upgradePlan(id, plan);
    });
  }

  void signOut() {
    _repo.signOut().catchError((_) {});
    _user = null;
    _student = null;
    _company = null;
    notifyListeners();
  }
}
