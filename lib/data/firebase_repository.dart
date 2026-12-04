import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/application.dart';
import '../models/company_profile.dart';
import '../models/internship.dart';
import '../models/student_profile.dart';
import 'app_repository.dart';

/// Firebase backend: Authentication and Cloud Firestore. Resume files are
/// hosted on Cloudinary (free) instead of Firebase Storage.
///
/// Firestore layout:
///   users/{uid}            email, role ('student' | 'employer')
///   students/{uid}         student profile
///   companies/{uid}        company profile (includes plan)
///   internships/{id}       listings
///   applications/{internshipId_studentId}
///   notifications/{id}
class FirebaseRepository implements AppRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _students => _db.collection('students');
  CollectionReference<Map<String, dynamic>> get _companies => _db.collection('companies');
  CollectionReference<Map<String, dynamic>> get _internships =>
      _db.collection('internships');
  CollectionReference<Map<String, dynamic>> get _applications =>
      _db.collection('applications');
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');

  // ---------------------------------------------------------------- helpers
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AppException(_authMessage(e));
    } on FirebaseException catch (e) {
      throw AppException(_firebaseMessage(e));
    }
  }

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'Invalid email or password';
      case 'email-already-in-use':
        return 'Email already in use';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return 'Authentication failed (${e.code}).';
    }
  }

  String _firebaseMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to do that.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Cannot reach the server. Check your internet connection.';
      default:
        return 'Something went wrong (${e.code}).';
    }
  }

  DateTime _dt(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();

  Future<AppUser?> _loadAppUser(User user) async {
    final doc = await _users.doc(user.uid).get();
    final data = doc.data();
    if (data == null) return null;
    final role = UserRole.values.firstWhere(
      (r) => r.name == data['role'],
      orElse: () => UserRole.student,
    );
    return AppUser(id: user.uid, email: user.email ?? '', role: role);
  }

  Future<void> _addNotification(String userId, String title, String body) async {
    try {
      await _notifications.add({
        'userId': userId,
        'title': title,
        'body': body,
        'createdAt': Timestamp.now(),
        'read': false,
      });
    } catch (_) {
      // A failed alert should never block the action that triggered it.
    }
  }

  // ------------------------------------------------------------------- auth
  @override
  Future<AppUser?> currentUser() async {
    try {
      final user = await _auth.authStateChanges().first;
      if (user == null) return null;
      return await _loadAppUser(user);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<AppUser> signIn(String email, String password) => _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final appUser = await _loadAppUser(cred.user!);
        if (appUser == null) {
          await _auth.signOut();
          throw const AppException(
            'This account has no profile. Please register again.',
          );
        }
        return appUser;
      });

  Future<AppUser> _register({
    required String email,
    required String password,
    required UserRole role,
    required CollectionReference<Map<String, dynamic>> profileCollection,
    required Map<String, dynamic> profile,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    try {
      final batch = _db.batch();
      batch.set(_users.doc(user.uid), {
        'email': email.trim(),
        'role': role.name,
        'createdAt': Timestamp.now(),
      });
      batch.set(profileCollection.doc(user.uid), {...profile, 'userId': user.uid});
      await batch.commit();
    } catch (_) {
      // Roll back the auth account so the email can be used again.
      await user.delete();
      rethrow;
    }
    return AppUser(id: user.uid, email: email.trim(), role: role);
  }

  @override
  Future<AppUser> registerStudent({
    required String fullName,
    required String email,
    required String password,
    required String university,
    required String course,
    required String yearLevel,
  }) =>
      _guard(
        () => _register(
          email: email,
          password: password,
          role: UserRole.student,
          profileCollection: _students,
          profile: {
            'fullName': fullName.trim(),
            'email': email.trim(),
            'contact': '',
            'university': university.trim(),
            'course': course,
            'yearLevel': yearLevel,
            'skills': <String>[],
            'preferredLocation': '',
            'resume': null,
          },
        ),
      );

  @override
  Future<AppUser> registerCompany({
    required String companyName,
    required String email,
    required String password,
    required String description,
    required String location,
    required String industry,
  }) =>
      _guard(
        () => _register(
          email: email,
          password: password,
          role: UserRole.employer,
          profileCollection: _companies,
          profile: {
            'companyName': companyName.trim(),
            'email': email.trim(),
            'description': description.trim(),
            'industry': industry,
            'location': location.trim(),
            'contact': '',
            'verified': false,
            'plan': SubscriptionPlan.free.name,
          },
        ),
      );

  // --------------------------------------------------------------- profiles
  StudentProfile _studentFrom(String id, Map<String, dynamic> m) {
    final r = m['resume'];
    return StudentProfile(
      userId: id,
      fullName: m['fullName'] ?? '',
      email: m['email'] ?? '',
      contact: m['contact'] ?? '',
      university: m['university'] ?? '',
      course: m['course'] ?? '',
      yearLevel: m['yearLevel'] ?? '',
      skills: List<String>.from(m['skills'] ?? const []),
      preferredLocation: m['preferredLocation'] ?? '',
      resume: r is Map
          ? ResumeFile(
              name: r['name'] ?? '',
              sizeBytes: (r['size'] ?? 0) as int,
              url: r['url'] as String?,
            )
          : null,
    );
  }

  Map<String, dynamic> _studentToMap(StudentProfile p) => {
        'userId': p.userId,
        'fullName': p.fullName,
        'email': p.email,
        'contact': p.contact,
        'university': p.university,
        'course': p.course,
        'yearLevel': p.yearLevel,
        'skills': p.skills,
        'preferredLocation': p.preferredLocation,
        'resume': p.resume == null
            ? null
            : {
                'name': p.resume!.name,
                'size': p.resume!.sizeBytes,
                'url': p.resume!.url,
              },
      };

  CompanyProfile _companyFrom(String id, Map<String, dynamic> m) {
    return CompanyProfile(
      userId: id,
      companyName: m['companyName'] ?? '',
      email: m['email'] ?? '',
      description: m['description'] ?? '',
      industry: m['industry'] ?? '',
      location: m['location'] ?? '',
      contact: m['contact'] ?? '',
      verified: m['verified'] ?? false,
      plan: SubscriptionPlan.values.firstWhere(
        (p) => p.name == m['plan'],
        orElse: () => SubscriptionPlan.free,
      ),
    );
  }

  Map<String, dynamic> _companyToMap(CompanyProfile p) => {
        'userId': p.userId,
        'companyName': p.companyName,
        'email': p.email,
        'description': p.description,
        'industry': p.industry,
        'location': p.location,
        'contact': p.contact,
        'verified': p.verified,
        'plan': p.plan.name,
      };

  @override
  Future<StudentProfile> getStudentProfile(String userId) => _guard(() async {
        final doc = await _students.doc(userId).get();
        final data = doc.data();
        if (data == null) throw const AppException('Student profile not found');
        return _studentFrom(doc.id, data);
      });

  @override
  Future<StudentProfile> saveStudentProfile(StudentProfile profile) =>
      _guard(() async {
        await _students.doc(profile.userId).set(_studentToMap(profile));
        return profile;
      });

  @override
  Future<CompanyProfile> getCompanyProfile(String userId) => _guard(() async {
        final doc = await _companies.doc(userId).get();
        final data = doc.data();
        if (data == null) throw const AppException('Company profile not found');
        return _companyFrom(doc.id, data);
      });

  @override
  Future<CompanyProfile> saveCompanyProfile(CompanyProfile profile) =>
      _guard(() async {
        await _companies.doc(profile.userId).set(_companyToMap(profile));
        return profile;
      });

  @override
  Future<CompanyProfile> upgradePlan(String companyId, SubscriptionPlan plan) =>
      _guard(() async {
        // Simulated upgrade. Real payments must be confirmed server-side.
        await _companies.doc(companyId).update({'plan': plan.name});
        return getCompanyProfile(companyId);
      });

  // ---------------------------------------------------------------- resumes
  @override
  Future<ResumeFile> uploadResume(String userId, ResumeFile file) =>
      _guard(() async {
        final bytes = file.bytes;
        if (bytes == null) return file;

        final cloud = AppConstants.cloudinaryCloudName;
        final preset = AppConstants.cloudinaryUploadPreset;
        if (cloud.startsWith('YOUR_') || preset.startsWith('YOUR_')) {
          throw const AppException(
            'Resume upload is not set up yet. Add your Cloudinary details in constants.dart.',
          );
        }

        final safeName = file.name.replaceAll(RegExp(r'[^\w.\-]'), '_');
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('https://api.cloudinary.com/v1_1/$cloud/raw/upload'),
        )
          ..fields['upload_preset'] = preset
          ..fields['public_id'] =
              'ojtconnect/resumes/$userId/${DateTime.now().millisecondsSinceEpoch}_$safeName'
          ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: safeName));

        final streamed = await request.send().timeout(const Duration(seconds: 60));
        final response = await http.Response.fromStream(streamed);
        if (response.statusCode != 200) {
          throw AppException(
            'Resume upload failed (${response.statusCode}). Check your Cloudinary preset.',
          );
        }
        final url = (jsonDecode(response.body) as Map<String, dynamic>)['secure_url'];
        if (url is! String) {
          throw const AppException('Resume upload failed. Please try again.');
        }
        return ResumeFile(name: file.name, sizeBytes: file.sizeBytes, url: url);
      });

  // ------------------------------------------------------------ internships
  Internship _internshipFrom(String id, Map<String, dynamic> m) {
    return Internship(
      id: id,
      companyId: m['companyId'] ?? '',
      companyName: m['companyName'] ?? '',
      title: m['title'] ?? '',
      description: m['description'] ?? '',
      qualifications: m['qualifications'] ?? '',
      preferredPrograms: List<String>.from(m['preferredPrograms'] ?? const []),
      skills: List<String>.from(m['skills'] ?? const []),
      location: m['location'] ?? '',
      industry: m['industry'] ?? '',
      slots: (m['slots'] ?? 1) as int,
      hours: (m['hours'] ?? 0) as int,
      arrangement: Arrangement.values.firstWhere(
        (a) => a.name == m['arrangement'],
        orElse: () => Arrangement.onsite,
      ),
      deadline: _dt(m['deadline']),
      postedAt: _dt(m['postedAt']),
      active: m['active'] ?? true,
    );
  }

  Map<String, dynamic> _internshipToMap(Internship i, DateTime postedAt) => {
        'companyId': i.companyId,
        'companyName': i.companyName,
        'title': i.title,
        'description': i.description,
        'qualifications': i.qualifications,
        'preferredPrograms': i.preferredPrograms,
        'skills': i.skills,
        'location': i.location,
        'industry': i.industry,
        'slots': i.slots,
        'hours': i.hours,
        'arrangement': i.arrangement.name,
        'deadline': Timestamp.fromDate(i.deadline),
        'postedAt': Timestamp.fromDate(postedAt),
        'active': i.active,
      };

  @override
  Future<List<Internship>> getOpenInternships() => _guard(() async {
        final snap = await _internships.where('active', isEqualTo: true).get();
        final list = snap.docs
            .map((d) => _internshipFrom(d.id, d.data()))
            .where((i) => i.isOpen)
            .toList()
          ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
        return list;
      });

  @override
  Future<List<Internship>> getCompanyInternships(String companyId) =>
      _guard(() async {
        final snap = await _internships.where('companyId', isEqualTo: companyId).get();
        final list = snap.docs.map((d) => _internshipFrom(d.id, d.data())).toList()
          ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
        return list;
      });

  Future<void> _checkPlanLimit(String companyId) async {
    final company = await getCompanyProfile(companyId);
    if (company.isPremium) return;
    final snap = await _internships
        .where('companyId', isEqualTo: companyId)
        .where('active', isEqualTo: true)
        .get();
    final active =
        snap.docs.map((d) => _internshipFrom(d.id, d.data())).where((i) => i.isOpen).length;
    if (active >= AppConstants.freeListingLimit) {
      throw PlanLimitException(
        'Free accounts can keep up to ${AppConstants.freeListingLimit} active '
        'listings. Upgrade to Premium to publish more.',
      );
    }
  }

  @override
  Future<Internship> createInternship(Internship internship) => _guard(() async {
        await _checkPlanLimit(internship.companyId);
        final now = DateTime.now();
        final ref = _internships.doc();
        await ref.set(_internshipToMap(internship, now));
        return Internship(
          id: ref.id,
          companyId: internship.companyId,
          companyName: internship.companyName,
          title: internship.title,
          description: internship.description,
          qualifications: internship.qualifications,
          preferredPrograms: internship.preferredPrograms,
          skills: internship.skills,
          location: internship.location,
          industry: internship.industry,
          slots: internship.slots,
          hours: internship.hours,
          arrangement: internship.arrangement,
          deadline: internship.deadline,
          postedAt: now,
        );
      });

  @override
  Future<Internship> setInternshipActive(String internshipId, bool active) =>
      _guard(() async {
        final ref = _internships.doc(internshipId);
        final doc = await ref.get();
        final data = doc.data();
        if (data == null) throw const AppException('Listing not found');
        final current = _internshipFrom(doc.id, data);
        if (active && !current.isOpen) {
          if (current.isExpired) {
            throw const AppException(
              'This listing is past its deadline and cannot be reopened.',
            );
          }
          await _checkPlanLimit(current.companyId);
        }
        await ref.update({'active': active});
        return current.copyWith(active: active);
      });

  // ----------------------------------------------------------- applications
  List<Map<String, dynamic>> _historyToList(List<StatusChange> history) => [
        for (final h in history)
          {'status': h.status.name, 'at': Timestamp.fromDate(h.at)},
      ];

  Application _applicationFrom(String id, Map<String, dynamic> m) {
    final history = <StatusChange>[
      for (final h in (m['history'] as List? ?? const []))
        StatusChange(
          status: ApplicationStatus.values.firstWhere(
            (s) => s.name == (h as Map)['status'],
            orElse: () => ApplicationStatus.pending,
          ),
          at: _dt(h['at']),
        ),
    ];
    return Application(
      id: id,
      internshipId: m['internshipId'] ?? '',
      internshipTitle: m['internshipTitle'] ?? '',
      companyId: m['companyId'] ?? '',
      companyName: m['companyName'] ?? '',
      studentId: m['studentId'] ?? '',
      studentName: m['studentName'] ?? '',
      studentUniversity: m['studentUniversity'] ?? '',
      studentCourse: m['studentCourse'] ?? '',
      studentYearLevel: m['studentYearLevel'] ?? '',
      resumeName: m['resumeName'] ?? '',
      resumeUrl: m['resumeUrl'] as String?,
      appliedAt: _dt(m['appliedAt']),
      status: ApplicationStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => ApplicationStatus.pending,
      ),
      history: history,
    );
  }

  @override
  Future<Application> submitApplication({
    required Internship internship,
    required StudentProfile student,
    required ResumeFile resume,
  }) =>
      _guard(() async {
        // One application per student per listing: the id is deterministic.
        final ref = _applications.doc('${internship.id}_${student.userId}');
        final existing = await ref.get();
        if (existing.exists) throw const AppException('You have already applied');
        if (!internship.isOpen) {
          throw const AppException(
            'This internship is no longer accepting applications.',
          );
        }
        final now = DateTime.now();
        final app = Application(
          id: ref.id,
          internshipId: internship.id,
          internshipTitle: internship.title,
          companyId: internship.companyId,
          companyName: internship.companyName,
          studentId: student.userId,
          studentName: student.fullName,
          studentUniversity: student.university,
          studentCourse: student.course,
          studentYearLevel: student.yearLevel,
          resumeName: resume.name,
          resumeUrl: resume.url,
          appliedAt: now,
          status: ApplicationStatus.pending,
          history: [StatusChange(status: ApplicationStatus.pending, at: now)],
        );
        await ref.set({
          'internshipId': app.internshipId,
          'internshipTitle': app.internshipTitle,
          'companyId': app.companyId,
          'companyName': app.companyName,
          'studentId': app.studentId,
          'studentName': app.studentName,
          'studentUniversity': app.studentUniversity,
          'studentCourse': app.studentCourse,
          'studentYearLevel': app.studentYearLevel,
          'resumeName': app.resumeName,
          'resumeUrl': app.resumeUrl,
          'appliedAt': Timestamp.fromDate(now),
          'status': app.status.name,
          'history': _historyToList(app.history),
        });
        await _addNotification(
          internship.companyId,
          'New applicant',
          '${student.fullName} applied for ${internship.title}.',
        );
        return app;
      });

  @override
  Future<List<Application>> getStudentApplications(String studentId) =>
      _guard(() async {
        final snap = await _applications.where('studentId', isEqualTo: studentId).get();
        final list = snap.docs.map((d) => _applicationFrom(d.id, d.data())).toList()
          ..sort((a, b) => b.lastUpdate.compareTo(a.lastUpdate));
        return list;
      });

  @override
  Future<List<Application>> getCompanyApplications(String companyId) =>
      _guard(() async {
        final snap = await _applications.where('companyId', isEqualTo: companyId).get();
        final list = snap.docs.map((d) => _applicationFrom(d.id, d.data())).toList()
          ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
        return list;
      });

  @override
  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status,
  ) =>
      _guard(() async {
        final ref = _applications.doc(applicationId);
        final doc = await ref.get();
        final data = doc.data();
        if (data == null) throw const AppException('Application not found');
        final current = _applicationFrom(doc.id, data);
        if (current.status == status) return current;
        final updated = current.withStatus(status);
        await ref.update({
          'status': updated.status.name,
          'history': _historyToList(updated.history),
        });
        await _addNotification(
          updated.studentId,
          'Application ${status.label.toLowerCase()}',
          '${updated.companyName} updated your application for '
              '${updated.internshipTitle} to ${status.label}.',
        );
        return updated;
      });

  // ---------------------------------------------------------- notifications
  @override
  Future<List<AppNotification>> getNotifications(String userId) => _guard(() async {
        final snap = await _notifications.where('userId', isEqualTo: userId).get();
        final list = snap.docs.map((d) {
          final m = d.data();
          return AppNotification(
            id: d.id,
            userId: userId,
            title: m['title'] ?? '',
            body: m['body'] ?? '',
            createdAt: _dt(m['createdAt']),
            read: m['read'] ?? false,
          );
        }).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _notifications.doc(notificationId).update({'read': true});
    } catch (_) {}
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    try {
      final snap = await _notifications.where('userId', isEqualTo: userId).get();
      final batch = _db.batch();
      for (final d in snap.docs) {
        if (d.data()['read'] != true) batch.update(d.reference, {'read': true});
      }
      await batch.commit();
    } catch (_) {}
  }
}
