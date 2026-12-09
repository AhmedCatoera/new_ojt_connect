import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/format.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/application.dart';
import '../models/chat.dart';
import '../models/company_profile.dart';
import '../models/internship.dart';
import '../models/resume.dart';
import '../models/student_profile.dart';
import '../models/subscription.dart';
import 'app_repository.dart';

/// Normalized Firebase backend: Authentication and Cloud Firestore. Resume files
/// are hosted on Cloudinary (free) and indexed in `resumes/{id}`.
///
/// Normalized Firestore layout (3NF):
///   users/{uid}                                   email, role, createdAt
///   students/{uid}                                firstName, middleName, lastName, suffix,
///                                                 contactNumber, university, program,
///                                                 yearLevel (int), skills, preferredCity,
///                                                 defaultResumeId
///   companies/{uid}                               companyName, description, industry,
///                                                 city, address, contactNumber, verified
///   subscriptions/{companyId}                     plan, updatedAt
///   resumes/{resumeId}                            studentId, fileName, sizeBytes, url, uploadedAt
///   internships/{id}                              companyId, title, description, qualifications,
///                                                 preferredPrograms, skills, city, address,
///                                                 industry, slots, hours, arrangement,
///                                                 deadline, postedAt, active
///   applications/{internshipId_studentId}         internshipId, companyId, studentId, resumeId,
///                                                 status, appliedAt, updatedAt
///   applications/{id}/status_history/{eventId}    status, changedAt, changedBy
///   notifications/{id}                            userId, type, referenceId, title, body,
///                                                 read, createdAt
class FirebaseRepository implements AppRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _students =>
      _db.collection('students');
  CollectionReference<Map<String, dynamic>> get _companies =>
      _db.collection('companies');
  CollectionReference<Map<String, dynamic>> get _subscriptions =>
      _db.collection('subscriptions');
  CollectionReference<Map<String, dynamic>> get _resumes =>
      _db.collection('resumes');
  CollectionReference<Map<String, dynamic>> get _internships =>
      _db.collection('internships');
  CollectionReference<Map<String, dynamic>> get _applications =>
      _db.collection('applications');
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');
  CollectionReference<Map<String, dynamic>> get _conversations =>
      _db.collection('conversations');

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

  /// Batch-fetches documents by ID in chunks of 30 (Firestore `whereIn` limit)
  /// to resolve foreign keys without N+1 queries.
  Future<Map<String, Map<String, dynamic>>> _getDocsByIds(
    CollectionReference<Map<String, dynamic>> col,
    Iterable<String> ids,
  ) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
    if (unique.isEmpty) return {};

    final chunks = <List<String>>[];
    for (var i = 0; i < unique.length; i += 30) {
      final end = i + 30 < unique.length ? i + 30 : unique.length;
      chunks.add(unique.sublist(i, end));
    }

    final snaps = await Future.wait(
      chunks.map((c) => col.where(FieldPath.documentId, whereIn: c).get()),
    );
    final result = <String, Map<String, dynamic>>{};
    for (final snap in snaps) {
      for (final doc in snap.docs) {
        result[doc.id] = doc.data();
      }
    }
    return result;
  }

  Future<AppUser?> _loadAppUser(User user) async {
    final doc = await _users.doc(user.uid).get();
    final data = doc.data();
    if (data == null) return null;
    final role = UserRole.values.firstWhere(
      (r) => r.name == data['role'],
      orElse: () => UserRole.student,
    );
    return AppUser(
      id: user.uid,
      email: (data['email'] as String?) ?? user.email ?? '',
      role: role,
    );
  }

  Future<void> _addNotification({
    required String userId,
    required NotificationType type,
    String? referenceId,
    required String title,
    required String body,
  }) async {
    try {
      await _notifications.add({
        'userId': userId,
        'type': type.name,
        'referenceId': referenceId,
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
  Future<void> sendPasswordResetEmail(String email) => _guard(() async {
        await _auth.sendPasswordResetEmail(email: email.trim());
      });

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
    bool createSubscription = false,
  }) async {
    final cleanEmail = email.trim();
    final cred = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final user = cred.user!;
    try {
      final now = Timestamp.now();
      final batch = _db.batch();
      batch.set(_users.doc(user.uid), {
        'email': cleanEmail,
        'role': role.name,
        'createdAt': now,
      });
      batch.set(profileCollection.doc(user.uid), profile);
      if (createSubscription) {
        batch.set(_subscriptions.doc(user.uid), {
          'plan': SubscriptionPlan.free.name,
          'updatedAt': now,
        });
      }
      await batch.commit();
    } catch (_) {
      // Roll back the auth account so the email can be used again.
      await user.delete();
      rethrow;
    }
    return AppUser(id: user.uid, email: cleanEmail, role: role);
  }

  @override
  Future<AppUser> registerStudent({
    required String firstName,
    String middleName = '',
    required String lastName,
    String suffix = '',
    required String email,
    required String password,
    required String university,
    required String program,
    required int yearLevel,
  }) =>
      _guard(
        () => _register(
          email: email,
          password: password,
          role: UserRole.student,
          profileCollection: _students,
          profile: {
            'firstName': firstName.trim(),
            'middleName': middleName.trim(),
            'lastName': lastName.trim(),
            'suffix': suffix.trim(),
            'contactNumber': '',
            'university': university.trim(),
            'program': program,
            'yearLevel': yearLevel,
            'skills': <String>[],
            'preferredCity': '',
            'defaultResumeId': null,
          },
        ),
      );

  @override
  Future<AppUser> registerCompany({
    required String companyName,
    required String email,
    required String password,
    required String description,
    required String city,
    String address = '',
    required String industry,
  }) =>
      _guard(
        () => _register(
          email: email,
          password: password,
          role: UserRole.employer,
          profileCollection: _companies,
          createSubscription: true,
          profile: {
            'companyName': companyName.trim(),
            'description': description.trim(),
            'industry': industry,
            'city': city.trim(),
            'address': address.trim(),
            'contactNumber': '',
            'verified': false,
          },
        ),
      );

  // --------------------------------------------------------------- profiles
  Resume _resumeFrom(String id, Map<String, dynamic> m) {
    return Resume(
      id: id,
      studentId: (m['studentId'] as String?) ?? '',
      fileName: (m['fileName'] as String?) ?? '',
      sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
      url: m['url'] as String?,
      uploadedAt: m['uploadedAt'] is Timestamp
          ? (m['uploadedAt'] as Timestamp).toDate()
          : null,
    );
  }

  StudentProfile _studentFrom(
    String id,
    Map<String, dynamic> m, {
    required String email,
    Resume? defaultResume,
  }) {
    return StudentProfile(
      userId: id,
      firstName: (m['firstName'] as String?) ?? '',
      middleName: (m['middleName'] as String?) ?? '',
      lastName: (m['lastName'] as String?) ?? '',
      suffix: (m['suffix'] as String?) ?? '',
      email: email,
      contactNumber: (m['contactNumber'] as String?) ?? '',
      university: (m['university'] as String?) ?? '',
      program: (m['program'] as String?) ?? '',
      yearLevel: (m['yearLevel'] as num?)?.toInt() ?? 1,
      skills: List<String>.from(m['skills'] ?? const []),
      preferredCity: (m['preferredCity'] as String?) ?? '',
      defaultResumeId: m['defaultResumeId'] as String?,
      defaultResume: defaultResume,
    );
  }

  Map<String, dynamic> _studentToMap(StudentProfile p) => {
        'firstName': p.firstName.trim(),
        'middleName': p.middleName.trim(),
        'lastName': p.lastName.trim(),
        'suffix': p.suffix.trim(),
        'contactNumber': p.contactNumber.trim(),
        'university': p.university.trim(),
        'program': p.program,
        'yearLevel': p.yearLevel,
        'skills': normalizeSkills(p.skills),
        'preferredCity': p.preferredCity.trim(),
        'defaultResumeId': p.defaultResumeId,
      };

  Subscription _subscriptionFrom(String companyId, Map<String, dynamic>? m) {
    if (m == null) return Subscription.free(companyId);
    final plan = SubscriptionPlan.values.firstWhere(
      (p) => p.name == m['plan'],
      orElse: () => SubscriptionPlan.free,
    );
    return Subscription(
      companyId: companyId,
      plan: plan,
      updatedAt: _dt(m['updatedAt']),
    );
  }

  CompanyProfile _companyFrom(
    String id,
    Map<String, dynamic> m, {
    required String email,
    required Subscription subscription,
  }) {
    return CompanyProfile(
      userId: id,
      companyName: (m['companyName'] as String?) ?? '',
      email: email,
      description: (m['description'] as String?) ?? '',
      industry: (m['industry'] as String?) ?? '',
      city: (m['city'] as String?) ?? '',
      address: (m['address'] as String?) ?? '',
      contactNumber: (m['contactNumber'] as String?) ?? '',
      verified: (m['verified'] as bool?) ?? false,
      subscription: subscription,
    );
  }

  @override
  Future<StudentProfile> getStudentProfile(String userId) => _guard(() async {
        final results = await Future.wait([
          _students.doc(userId).get(),
          _users.doc(userId).get(),
        ]);
        final studentDoc = results[0];
        final userDoc = results[1];
        final data = studentDoc.data();
        if (data == null) throw const AppException('Student profile not found');

        final email = (userDoc.data()?['email'] as String?) ?? '';
        Resume? defaultResume;
        final resumeId = data['defaultResumeId'] as String?;
        if (resumeId != null && resumeId.isNotEmpty) {
          final resumeDoc = await _resumes.doc(resumeId).get();
          final rData = resumeDoc.data();
          if (rData != null) defaultResume = _resumeFrom(resumeDoc.id, rData);
        }
        return _studentFrom(
          studentDoc.id,
          data,
          email: email,
          defaultResume: defaultResume,
        );
      });

  @override
  Future<StudentProfile> saveStudentProfile(StudentProfile profile) =>
      _guard(() async {
        final normalized = profile.copyWith(
          firstName: profile.firstName.trim(),
          middleName: profile.middleName.trim(),
          lastName: profile.lastName.trim(),
          suffix: profile.suffix.trim(),
          contactNumber: profile.contactNumber.trim(),
          university: profile.university.trim(),
          skills: normalizeSkills(profile.skills),
          preferredCity: profile.preferredCity.trim(),
        );
        await _students.doc(normalized.userId).set(_studentToMap(normalized));
        return normalized;
      });

  @override
  Future<CompanyProfile> getCompanyProfile(String userId) => _guard(() async {
        final results = await Future.wait([
          _companies.doc(userId).get(),
          _users.doc(userId).get(),
          _subscriptions.doc(userId).get(),
        ]);
        final companyDoc = results[0];
        final userDoc = results[1];
        final subDoc = results[2];
        final data = companyDoc.data();
        if (data == null) throw const AppException('Company profile not found');

        return _companyFrom(
          companyDoc.id,
          data,
          email: (userDoc.data()?['email'] as String?) ?? '',
          subscription: _subscriptionFrom(companyDoc.id, subDoc.data()),
        );
      });

  @override
  Future<CompanyProfile> saveCompanyProfile(CompanyProfile profile) =>
      _guard(() async {
        final normalized = profile.copyWith(
          companyName: profile.companyName.trim(),
          description: profile.description.trim(),
          city: profile.city.trim(),
          address: profile.address.trim(),
          contactNumber: profile.contactNumber.trim(),
        );
        // Update only editable profile fields so `verified` is never touched.
        await _companies.doc(normalized.userId).update({
          'companyName': normalized.companyName,
          'description': normalized.description,
          'industry': normalized.industry,
          'city': normalized.city,
          'address': normalized.address,
          'contactNumber': normalized.contactNumber,
        });
        return normalized;
      });

  @override
  Future<CompanyProfile> upgradePlan(
    String companyId,
    SubscriptionPlan plan,
  ) =>
      _guard(() async {
        // Simulated upgrade stored in `subscriptions/{companyId}`.
        // Real payments must be confirmed server-side.
        await _subscriptions.doc(companyId).set({
          'plan': plan.name,
          'updatedAt': Timestamp.now(),
        });
        return getCompanyProfile(companyId);
      });

  // ---------------------------------------------------------------- resumes
  @override
  Future<Resume> uploadResume(String userId, Resume file) => _guard(() async {
        if (file.isUploaded) return file;
        final bytes = file.bytes;
        if (bytes == null || bytes.isEmpty) {
          throw const AppException(
            'Could not read the selected resume file. Please pick it again.',
          );
        }

        final cloud = AppConstants.cloudinaryCloudName;
        final preset = AppConstants.cloudinaryUploadPreset;
        if (cloud.startsWith('YOUR_') || preset.startsWith('YOUR_')) {
          throw const AppException(
            'Resume upload is not set up yet. Add your Cloudinary details in constants.dart.',
          );
        }

        final safeName = file.fileName.replaceAll(RegExp(r'[^\w.\-]'), '_');
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('https://api.cloudinary.com/v1_1/$cloud/raw/upload'),
        )
          ..fields['upload_preset'] = preset
          ..fields['public_id'] =
              'ojtconnect/resumes/$userId/${DateTime.now().millisecondsSinceEpoch}_$safeName'
          ..files.add(
            http.MultipartFile.fromBytes('file', bytes, filename: safeName),
          );

        final streamed =
            await request.send().timeout(const Duration(seconds: 60));
        final response = await http.Response.fromStream(streamed);
        if (response.statusCode != 200) {
          throw AppException(
            'Resume upload failed (${response.statusCode}). Check your Cloudinary preset.',
          );
        }
        final url =
            (jsonDecode(response.body) as Map<String, dynamic>)['secure_url'];
        if (url is! String) {
          throw const AppException('Resume upload failed. Please try again.');
        }

        final now = DateTime.now();
        final ref = _resumes.doc();
        await ref.set({
          'studentId': userId,
          'fileName': file.fileName,
          'sizeBytes': file.sizeBytes,
          'url': url,
          'uploadedAt': Timestamp.fromDate(now),
        });
        return Resume(
          id: ref.id,
          studentId: userId,
          fileName: file.fileName,
          sizeBytes: file.sizeBytes,
          url: url,
          uploadedAt: now,
        );
      });

  // ------------------------------------------------------------ internships
  Internship _internshipFrom(
    String id,
    Map<String, dynamic> m, {
    required String companyName,
  }) {
    return Internship(
      id: id,
      companyId: (m['companyId'] as String?) ?? '',
      companyName: companyName,
      title: (m['title'] as String?) ?? '',
      description: (m['description'] as String?) ?? '',
      qualifications: (m['qualifications'] as String?) ?? '',
      preferredPrograms: List<String>.from(m['preferredPrograms'] ?? const []),
      skills: List<String>.from(m['skills'] ?? const []),
      city: (m['city'] as String?) ?? '',
      address: (m['address'] as String?) ?? '',
      industry: (m['industry'] as String?) ?? '',
      slots: (m['slots'] as num?)?.toInt() ?? 1,
      hours: (m['hours'] as num?)?.toInt() ?? 0,
      arrangement: Arrangement.values.firstWhere(
        (a) => a.name == m['arrangement'],
        orElse: () => Arrangement.onsite,
      ),
      deadline: _dt(m['deadline']),
      postedAt: _dt(m['postedAt']),
      active: (m['active'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> _internshipToMap(Internship i, DateTime postedAt) => {
        'companyId': i.companyId,
        'title': i.title.trim(),
        'description': i.description.trim(),
        'qualifications': i.qualifications.trim(),
        'preferredPrograms': i.preferredPrograms,
        'skills': normalizeSkills(i.skills),
        'city': i.city.trim(),
        'address': i.address.trim(),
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
        final companyIds = snap.docs
            .map((d) => (d.data()['companyId'] as String?) ?? '')
            .where((id) => id.isNotEmpty);
        final companies = await _getDocsByIds(_companies, companyIds);

        final list = snap.docs
            .map((d) {
              final data = d.data();
              final cId = (data['companyId'] as String?) ?? '';
              final cName = (companies[cId]?['companyName'] as String?) ?? '';
              return _internshipFrom(d.id, data, companyName: cName);
            })
            .where((i) => i.isOpen)
            .toList()
          ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
        return list;
      });

  @override
  Future<List<Internship>> getCompanyInternships(String companyId) =>
      _guard(() async {
        final results = await Future.wait([
          _internships.where('companyId', isEqualTo: companyId).get(),
          _companies.doc(companyId).get(),
        ]);
        final snap = results[0] as QuerySnapshot<Map<String, dynamic>>;
        final companyDoc = results[1] as DocumentSnapshot<Map<String, dynamic>>;
        final companyName =
            (companyDoc.data()?['companyName'] as String?) ?? '';

        final list = snap.docs
            .map((d) => _internshipFrom(d.id, d.data(), companyName: companyName))
            .toList()
          ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
        return list;
      });

  Future<void> _checkPlanLimit(String companyId) async {
    final subDoc = await _subscriptions.doc(companyId).get();
    final sub = _subscriptionFrom(companyId, subDoc.data());
    if (sub.isPremium) return;

    final snap = await _internships
        .where('companyId', isEqualTo: companyId)
        .where('active', isEqualTo: true)
        .get();
    final active = snap.docs
        .map((d) => _internshipFrom(d.id, d.data(), companyName: ''))
        .where((i) => i.isOpen)
        .length;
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
        final normalizedSkills = normalizeSkills(internship.skills);
        await ref.set(_internshipToMap(internship, now));
        return Internship(
          id: ref.id,
          companyId: internship.companyId,
          companyName: internship.companyName,
          title: internship.title.trim(),
          description: internship.description.trim(),
          qualifications: internship.qualifications.trim(),
          preferredPrograms: internship.preferredPrograms,
          skills: normalizedSkills,
          city: internship.city.trim(),
          address: internship.address.trim(),
          industry: internship.industry,
          slots: internship.slots,
          hours: internship.hours,
          arrangement: internship.arrangement,
          deadline: internship.deadline,
          postedAt: now,
        );
      });

  @override
  Future<Internship> updateInternship(Internship internship) => _guard(() async {
        final ref = _internships.doc(internship.id);
        final doc = await ref.get();
        final data = doc.data();
        if (data == null) throw const AppException('Listing not found');

        final current = _internshipFrom(
          doc.id,
          data,
          companyName: internship.companyName,
        );
        // If this update transitions an inactive/expired listing back to open,
        // enforce the free-plan active listing limit.
        if (!current.isOpen && internship.isOpen) {
          await _checkPlanLimit(current.companyId);
        }

        final normalizedSkills = normalizeSkills(internship.skills);
        await ref.update({
          'title': internship.title.trim(),
          'description': internship.description.trim(),
          'qualifications': internship.qualifications.trim(),
          'preferredPrograms': internship.preferredPrograms,
          'skills': normalizedSkills,
          'city': internship.city.trim(),
          'address': internship.address.trim(),
          'industry': internship.industry,
          'slots': internship.slots,
          'hours': internship.hours,
          'arrangement': internship.arrangement.name,
          'deadline': Timestamp.fromDate(internship.deadline),
          'active': internship.active,
        });

        return Internship(
          id: internship.id,
          companyId: current.companyId,
          companyName: internship.companyName,
          title: internship.title.trim(),
          description: internship.description.trim(),
          qualifications: internship.qualifications.trim(),
          preferredPrograms: internship.preferredPrograms,
          skills: normalizedSkills,
          city: internship.city.trim(),
          address: internship.address.trim(),
          industry: internship.industry,
          slots: internship.slots,
          hours: internship.hours,
          arrangement: internship.arrangement,
          deadline: internship.deadline,
          postedAt: current.postedAt,
          active: internship.active,
        );
      });

  @override
  Future<void> deleteInternship(String internshipId) => _guard(() async {
        final ref = _internships.doc(internshipId);
        final doc = await ref.get();
        if (!doc.exists) throw const AppException('Listing not found');
        await ref.delete();
      });

  @override
  Future<Internship> setInternshipActive(String internshipId, bool active) =>
      _guard(() async {
        final ref = _internships.doc(internshipId);
        final doc = await ref.get();
        final data = doc.data();
        if (data == null) throw const AppException('Listing not found');

        final companyId = (data['companyId'] as String?) ?? '';
        final companyDoc = await _companies.doc(companyId).get();
        final companyName =
            (companyDoc.data()?['companyName'] as String?) ?? '';

        final current = _internshipFrom(doc.id, data, companyName: companyName);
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
  CollectionReference<Map<String, dynamic>> _historyCol(String applicationId) =>
      _applications.doc(applicationId).collection('status_history');

  Future<List<StatusChange>> _loadStatusHistory(String applicationId) async {
    final snap =
        await _historyCol(applicationId).orderBy('changedAt').get();
    return snap.docs.map((d) {
      final m = d.data();
      return StatusChange(
        id: d.id,
        status: ApplicationStatus.values.firstWhere(
          (s) => s.name == m['status'],
          orElse: () => ApplicationStatus.pending,
        ),
        changedAt: _dt(m['changedAt']),
        changedBy: (m['changedBy'] as String?) ?? '',
      );
    }).toList();
  }

  Application _applicationFrom(
    String id,
    Map<String, dynamic> m, {
    required List<StatusChange> history,
    required String internshipTitle,
    required String companyName,
    StudentProfile? student,
    Resume? resume,
  }) {
    final appliedAt = _dt(m['appliedAt']);
    return Application(
      id: id,
      internshipId: (m['internshipId'] as String?) ?? '',
      companyId: (m['companyId'] as String?) ?? '',
      studentId: (m['studentId'] as String?) ?? '',
      resumeId: (m['resumeId'] as String?) ?? '',
      appliedAt: appliedAt,
      updatedAt: m['updatedAt'] is Timestamp ? _dt(m['updatedAt']) : appliedAt,
      status: ApplicationStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => ApplicationStatus.pending,
      ),
      history: history,
      internshipTitle: internshipTitle,
      companyName: companyName,
      student: student,
      resume: resume,
    );
  }

  Future<List<Application>> _hydrateApplications(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
    required bool includeStudents,
    String? studentOwnerId,
  }) async {
    if (docs.isEmpty) return [];

    final internshipIds = <String>{};
    final companyIds = <String>{};
    final studentIds = <String>{};
    final resumeIds = <String>{};

    for (final d in docs) {
      final m = d.data();
      final iId = (m['internshipId'] as String?) ?? '';
      final cId = (m['companyId'] as String?) ?? '';
      final sId = (m['studentId'] as String?) ?? '';
      final rId = (m['resumeId'] as String?) ?? '';
      if (iId.isNotEmpty) internshipIds.add(iId);
      if (cId.isNotEmpty) companyIds.add(cId);
      if (sId.isNotEmpty) studentIds.add(sId);
      if (rId.isNotEmpty) resumeIds.add(rId);
    }

    final internshipsFuture = _getDocsByIds(_internships, internshipIds);
    final companiesFuture = _getDocsByIds(_companies, companyIds);
    // Students query their own resumes with `where('studentId', ==)` so
    // Firestore security rules can verify ownership on list queries.
    final resumesFuture = studentOwnerId != null
        ? _resumes
            .where('studentId', isEqualTo: studentOwnerId)
            .get()
            .then((s) => {for (final d in s.docs) d.id: d.data()})
        : _getDocsByIds(_resumes, resumeIds);
    final historiesFuture = Future.wait(docs.map((d) => _loadStatusHistory(d.id)));
    final studentsFuture = includeStudents
        ? _getDocsByIds(_students, studentIds)
        : Future.value(<String, Map<String, dynamic>>{});
    final usersFuture = includeStudents
        ? _getDocsByIds(_users, studentIds)
        : Future.value(<String, Map<String, dynamic>>{});

    final internships = await internshipsFuture;
    final companies = await companiesFuture;
    final resumes = await resumesFuture;
    final histories = await historiesFuture;
    final students = await studentsFuture;
    final users = await usersFuture;

    final list = <Application>[];
    for (var i = 0; i < docs.length; i++) {
      final doc = docs[i];
      final m = doc.data();
      final iId = (m['internshipId'] as String?) ?? '';
      final cId = (m['companyId'] as String?) ?? '';
      final sId = (m['studentId'] as String?) ?? '';
      final rId = (m['resumeId'] as String?) ?? '';

      final resumeMap = resumes[rId];
      final resume = resumeMap == null ? null : _resumeFrom(rId, resumeMap);

      StudentProfile? student;
      if (includeStudents && students.containsKey(sId)) {
        student = _studentFrom(
          sId,
          students[sId]!,
          email: (users[sId]?['email'] as String?) ?? '',
        );
      }

      list.add(
        _applicationFrom(
          doc.id,
          m,
          history: histories[i],
          internshipTitle: (internships[iId]?['title'] as String?) ?? 'Internship',
          companyName: (companies[cId]?['companyName'] as String?) ?? 'Company',
          student: student,
          resume: resume,
        ),
      );
    }
    return list;
  }

  @override
  Future<Application> submitApplication({
    required Internship internship,
    required StudentProfile student,
    required Resume resume,
  }) =>
      _guard(() async {
        if (resume.id.isEmpty) {
          throw const AppException('Please upload your resume before submitting.');
        }

        // Verify live internship state in Firestore before applying.
        final listingDoc = await _internships.doc(internship.id).get();
        final listingData = listingDoc.data();
        if (listingData == null) {
          throw const AppException('This internship listing no longer exists.');
        }
        final liveListing = _internshipFrom(
          listingDoc.id,
          listingData,
          companyName: internship.companyName,
        );
        if (!liveListing.isOpen) {
          throw const AppException(
            'This internship is no longer accepting applications.',
          );
        }

        // One application per student per listing: deterministic ID.
        final ref = _applications.doc('${internship.id}_${student.userId}');
        final existing = await ref.get();
        if (existing.exists) {
          throw const AppException('You have already applied');
        }

        final now = DateTime.now();
        final ts = Timestamp.fromDate(now);
        final historyRef = _historyCol(ref.id).doc();

        final batch = _db.batch();
        batch.set(ref, {
          'internshipId': liveListing.id,
          'companyId': liveListing.companyId,
          'studentId': student.userId,
          'resumeId': resume.id,
          'status': ApplicationStatus.pending.name,
          'appliedAt': ts,
          'updatedAt': ts,
        });
        batch.set(historyRef, {
          'status': ApplicationStatus.pending.name,
          'changedAt': ts,
          'changedBy': student.userId,
        });
        await batch.commit();

        await _addNotification(
          userId: liveListing.companyId,
          type: NotificationType.newApplicant,
          referenceId: ref.id,
          title: 'New applicant',
          body: '${student.fullName} applied for ${liveListing.title}.',
        );

        return Application(
          id: ref.id,
          internshipId: liveListing.id,
          companyId: liveListing.companyId,
          studentId: student.userId,
          resumeId: resume.id,
          appliedAt: now,
          updatedAt: now,
          status: ApplicationStatus.pending,
          history: [
            StatusChange(
              id: historyRef.id,
              status: ApplicationStatus.pending,
              changedAt: now,
              changedBy: student.userId,
            ),
          ],
          internshipTitle: liveListing.title,
          companyName: liveListing.companyName,
          student: student,
          resume: resume,
        );
      });

  @override
  Future<List<Application>> getStudentApplications(String studentId) =>
      _guard(() async {
        final snap = await _applications
            .where('studentId', isEqualTo: studentId)
            .get();
        final list = await _hydrateApplications(
          snap.docs,
          includeStudents: false,
          studentOwnerId: studentId,
        );
        list.sort((a, b) => b.lastUpdate.compareTo(a.lastUpdate));
        return list;
      });

  @override
  Future<List<Application>> getCompanyApplications(String companyId) =>
      _guard(() async {
        final snap = await _applications
            .where('companyId', isEqualTo: companyId)
            .get();
        final list = await _hydrateApplications(
          snap.docs,
          includeStudents: true,
        );
        list.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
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

        final history = await _loadStatusHistory(doc.id);
        final iId = (data['internshipId'] as String?) ?? '';
        final cId = (data['companyId'] as String?) ?? '';
        final sId = (data['studentId'] as String?) ?? '';
        final rId = (data['resumeId'] as String?) ?? '';

        final joined = await Future.wait<DocumentSnapshot<Map<String, dynamic>>?>([
          _internships.doc(iId).get(),
          _companies.doc(cId).get(),
          _students.doc(sId).get(),
          _users.doc(sId).get(),
          rId.isNotEmpty ? _resumes.doc(rId).get() : Future.value(null),
        ]);

        final internshipDoc = joined[0]!;
        final companyDoc = joined[1]!;
        final studentDoc = joined[2]!;
        final userDoc = joined[3]!;
        final resumeDoc = joined[4];

        final student = studentDoc.data() == null
            ? null
            : _studentFrom(
                studentDoc.id,
                studentDoc.data()!,
                email: (userDoc.data()?['email'] as String?) ?? '',
              );
        final resume = resumeDoc?.data() == null
            ? null
            : _resumeFrom(resumeDoc!.id, resumeDoc.data()!);

        final current = _applicationFrom(
          doc.id,
          data,
          history: history,
          internshipTitle: (internshipDoc.data()?['title'] as String?) ?? '',
          companyName: (companyDoc.data()?['companyName'] as String?) ?? '',
          student: student,
          resume: resume,
        );

        if (current.status == status) return current;

        final now = DateTime.now();
        final ts = Timestamp.fromDate(now);
        final changedBy = _auth.currentUser?.uid ?? cId;
        final historyRef = _historyCol(doc.id).doc();

        final batch = _db.batch();
        batch.update(ref, {
          'status': status.name,
          'updatedAt': ts,
        });
        batch.set(historyRef, {
          'status': status.name,
          'changedAt': ts,
          'changedBy': changedBy,
        });
        await batch.commit();

        final updated = current.withStatus(
          status,
          changedBy: changedBy,
          at: now,
          eventId: historyRef.id,
        );

        await _addNotification(
          userId: updated.studentId,
          type: NotificationType.statusUpdated,
          referenceId: updated.id,
          title: 'Application ${status.label.toLowerCase()}',
          body: '${updated.companyName} updated your application for '
              '${updated.internshipTitle} to ${status.label}.',
        );
        return updated;
      });

  // ---------------------------------------------------------- notifications
  @override
  Future<List<AppNotification>> getNotifications(String userId) =>
      _guard(() async {
        final snap =
            await _notifications.where('userId', isEqualTo: userId).get();
        final list = snap.docs.map((d) {
          final m = d.data();
          final type = NotificationType.values.firstWhere(
            (t) => t.name == m['type'],
            orElse: () => NotificationType.general,
          );
          return AppNotification(
            id: d.id,
            userId: userId,
            type: type,
            referenceId: m['referenceId'] as String?,
            title: (m['title'] as String?) ?? '',
            body: (m['body'] as String?) ?? '',
            createdAt: _dt(m['createdAt']),
            read: (m['read'] as bool?) ?? false,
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
      final snap = await _notifications
          .where('userId', isEqualTo: userId)
          .where('read', isEqualTo: false)
          .get();
      if (snap.docs.isEmpty) return;

      // Chunk writes to stay safely within Firestore's 500-op batch limit.
      for (var i = 0; i < snap.docs.length; i += 450) {
        final end = i + 450 < snap.docs.length ? i + 450 : snap.docs.length;
        final batch = _db.batch();
        for (final d in snap.docs.sublist(i, end)) {
          batch.update(d.reference, {'read': true});
        }
        await batch.commit();
      }
    } catch (_) {}
  }

  // ------------------------------------------------------------------- chat
  CollectionReference<Map<String, dynamic>> _messagesCol(
    String conversationId,
  ) =>
      _conversations.doc(conversationId).collection('messages');

  ChatConversation _conversationFrom(
    String id,
    Map<String, dynamic> m, {
    required String companyName,
    required String studentName,
    required String studentInitials,
    String? internshipTitle,
  }) {
    final createdAt = _dt(m['createdAt']);
    return ChatConversation(
      id: id,
      companyId: (m['companyId'] as String?) ?? '',
      studentId: (m['studentId'] as String?) ?? '',
      internshipId: m['internshipId'] as String?,
      lastMessage: (m['lastMessage'] as String?) ?? '',
      lastMessageSenderId: (m['lastMessageSenderId'] as String?) ?? '',
      lastMessageAt:
          m['lastMessageAt'] is Timestamp ? _dt(m['lastMessageAt']) : createdAt,
      studentUnreadCount: (m['studentUnreadCount'] as num?)?.toInt() ?? 0,
      companyUnreadCount: (m['companyUnreadCount'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
      companyName: companyName,
      studentName: studentName,
      studentInitials: studentInitials,
      internshipTitle: internshipTitle,
    );
  }

  String _studentNameFromMap(Map<String, dynamic>? m) {
    if (m == null) return 'Student';
    final name = formatFullName(
      firstName: (m['firstName'] as String?) ?? '',
      middleName: (m['middleName'] as String?) ?? '',
      lastName: (m['lastName'] as String?) ?? '',
      suffix: (m['suffix'] as String?) ?? '',
    );
    return name.isEmpty ? 'Student' : name;
  }

  String _studentInitialsFromMap(Map<String, dynamic>? m) {
    if (m == null) return '?';
    return formatInitials(
      (m['firstName'] as String?) ?? '',
      (m['lastName'] as String?) ?? '',
    );
  }

  @override
  Future<List<ChatConversation>> getConversations(
    String userId,
    UserRole role,
  ) =>
      _guard(() async {
        final field = role == UserRole.student ? 'studentId' : 'companyId';
        final snap = await _conversations.where(field, isEqualTo: userId).get();
        if (snap.docs.isEmpty) return [];

        final companyIds = <String>{};
        final studentIds = <String>{};
        final internshipIds = <String>{};
        for (final d in snap.docs) {
          final m = d.data();
          final cId = (m['companyId'] as String?) ?? '';
          final sId = (m['studentId'] as String?) ?? '';
          final iId = m['internshipId'] as String?;
          if (cId.isNotEmpty) companyIds.add(cId);
          if (sId.isNotEmpty) studentIds.add(sId);
          if (iId != null && iId.isNotEmpty) internshipIds.add(iId);
        }

        final companiesFuture = _getDocsByIds(_companies, companyIds);
        final internshipsFuture = _getDocsByIds(_internships, internshipIds);
        final studentsFuture = role == UserRole.employer
            ? _getDocsByIds(_students, studentIds)
            : Future.value(<String, Map<String, dynamic>>{});

        final companies = await companiesFuture;
        final internships = await internshipsFuture;
        final students = await studentsFuture;

        final list = snap.docs.map((d) {
          final m = d.data();
          final cId = (m['companyId'] as String?) ?? '';
          final sId = (m['studentId'] as String?) ?? '';
          final iId = m['internshipId'] as String?;
          return _conversationFrom(
            d.id,
            m,
            companyName: (companies[cId]?['companyName'] as String?) ?? 'Company',
            studentName: _studentNameFromMap(students[sId]),
            studentInitials: _studentInitialsFromMap(students[sId]),
            internshipTitle:
                iId == null ? null : internships[iId]?['title'] as String?,
          );
        }).toList()
          ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
        return list;
      });

  @override
  Future<ChatConversation> openConversation({
    required String companyId,
    required String studentId,
    String? internshipId,
  }) =>
      _guard(() async {
        final id = '${companyId}_$studentId';
        final ref = _conversations.doc(id);
        final doc = await ref.get();
        Map<String, dynamic> data;

        if (!doc.exists || doc.data() == null) {
          final now = Timestamp.now();
          data = {
            'companyId': companyId,
            'studentId': studentId,
            'internshipId': internshipId,
            'lastMessage': '',
            'lastMessageSenderId': '',
            'lastMessageAt': now,
            'studentUnreadCount': 0,
            'companyUnreadCount': 0,
            'createdAt': now,
          };
          await ref.set(data);
        } else {
          data = Map<String, dynamic>.from(doc.data()!);
          if (internshipId != null &&
              internshipId.isNotEmpty &&
              data['internshipId'] != internshipId) {
            await ref.update({'internshipId': internshipId});
            data['internshipId'] = internshipId;
          }
        }

        final activeInternshipId = data['internshipId'] as String?;
        final joined =
            await Future.wait<DocumentSnapshot<Map<String, dynamic>>?>([
          _companies.doc(companyId).get(),
          _students.doc(studentId).get(),
          activeInternshipId != null && activeInternshipId.isNotEmpty
              ? _internships.doc(activeInternshipId).get()
              : Future.value(null),
        ]);

        final companyData = joined[0]?.data();
        final studentData = joined[1]?.data();
        final internshipData = joined[2]?.data();

        return _conversationFrom(
          id,
          data,
          companyName: (companyData?['companyName'] as String?) ?? 'Company',
          studentName: _studentNameFromMap(studentData),
          studentInitials: _studentInitialsFromMap(studentData),
          internshipTitle: internshipData?['title'] as String?,
        );
      });

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _messagesCol(conversationId)
        .orderBy('sentAt')
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final m = d.data();
              return ChatMessage(
                id: d.id,
                conversationId: conversationId,
                senderId: (m['senderId'] as String?) ?? '',
                text: (m['text'] as String?) ?? '',
                sentAt: _dt(m['sentAt']),
              );
            }).toList());
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required UserRole senderRole,
    required String text,
  }) =>
      _guard(() async {
        final clean = text.trim();
        if (clean.isEmpty) {
          throw const AppException('Please enter a message.');
        }

        final now = DateTime.now();
        final ts = Timestamp.fromDate(now);
        final convRef = _conversations.doc(conversationId);
        final msgRef = _messagesCol(conversationId).doc();
        final otherUnreadField = senderRole == UserRole.student
            ? 'companyUnreadCount'
            : 'studentUnreadCount';

        final batch = _db.batch();
        batch.set(msgRef, {
          'senderId': senderId,
          'text': clean,
          'sentAt': ts,
        });
        batch.update(convRef, {
          'lastMessage': clean,
          'lastMessageSenderId': senderId,
          'lastMessageAt': ts,
          otherUnreadField: FieldValue.increment(1),
        });
        await batch.commit();

        return ChatMessage(
          id: msgRef.id,
          conversationId: conversationId,
          senderId: senderId,
          text: clean,
          sentAt: now,
        );
      });

  @override
  Future<void> markConversationRead(
    String conversationId,
    UserRole readerRole,
  ) async {
    try {
      final field = readerRole == UserRole.student
          ? 'studentUnreadCount'
          : 'companyUnreadCount';
      await _conversations.doc(conversationId).update({field: 0});
    } catch (_) {}
  }
}
