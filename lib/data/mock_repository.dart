import 'dart:async';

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

/// In-memory implementation mirroring the normalized Firestore schema.
/// Data resets when the app restarts.
///
/// Demo accounts:
///   student@demo.com  / password123   (Student)
///   company@demo.com  / password123   (Employer, free plan)
///   premium@demo.com  / password123   (Employer, premium plan)
class MockRepository implements AppRepository {
  final Map<String, _Account> _users = {};
  final Map<String, _Account> _usersByEmail = {};
  final Map<String, _StudentRow> _students = {};
  final Map<String, _CompanyRow> _companies = {};
  final Map<String, Subscription> _subscriptions = {};
  final Map<String, Resume> _resumes = {};
  final Map<String, _InternshipRow> _internships = {};
  final Map<String, _ApplicationRow> _applications = {};
  final Map<String, List<StatusChange>> _statusHistory = {};
  final Map<String, _ConversationRow> _conversations = {};
  final Map<String, List<ChatMessage>> _messages = {};
  final StreamController<String> _chatChanges =
      StreamController<String>.broadcast();
  final List<AppNotification> _notifications = [];
  int _counter = 0;

  MockRepository() {
    _seed();
  }

  String _id(String prefix) {
    _counter++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_counter';
  }

  Future<void> _delay() => Future<void>.delayed(const Duration(milliseconds: 350));

  // ------------------------------------------------------------------ seed
  void _seed() {
    final now = DateTime.now();

    _addAccount('u_student1', 'student@demo.com', 'password123', UserRole.student);
    _resumes['r1'] = Resume(
      id: 'r1',
      studentId: 'u_student1',
      fileName: 'Maria_Santos_Resume.pdf',
      sizeBytes: 182400,
      uploadedAt: now.subtract(const Duration(days: 5)),
    );
    _students['u_student1'] = const _StudentRow(
      userId: 'u_student1',
      firstName: 'Maria',
      middleName: 'Clara',
      lastName: 'Santos',
      suffix: '',
      contactNumber: '0917 123 4567',
      university: 'University of the Philippines',
      program: 'BS Information Technology',
      yearLevel: 4,
      skills: ['Flutter', 'Dart', 'SQL', 'UI Design'],
      preferredCity: 'Quezon City',
      defaultResumeId: 'r1',
    );

    _addAccount('u_company1', 'company@demo.com', 'password123', UserRole.employer);
    _companies['u_company1'] = const _CompanyRow(
      userId: 'u_company1',
      companyName: 'TechNova Solutions',
      description:
          'A software startup building mobile and web products for local businesses.',
      industry: 'Information Technology',
      city: 'Quezon City',
      address: 'Katipunan Ave.',
      contactNumber: '02 8123 4567',
      verified: true,
    );
    _subscriptions['u_company1'] = Subscription(
      companyId: 'u_company1',
      plan: SubscriptionPlan.free,
      updatedAt: now.subtract(const Duration(days: 10)),
    );

    _addAccount('u_company2', 'premium@demo.com', 'password123', UserRole.employer);
    _companies['u_company2'] = const _CompanyRow(
      userId: 'u_company2',
      companyName: 'BrightPath Marketing',
      description:
          'A marketing and media agency that regularly welcomes student interns.',
      industry: 'Marketing and Media',
      city: 'Makati',
      address: 'Ayala Ave.',
      contactNumber: '02 8765 4321',
      verified: true,
    );
    _subscriptions['u_company2'] = Subscription(
      companyId: 'u_company2',
      plan: SubscriptionPlan.premium,
      updatedAt: now.subtract(const Duration(days: 10)),
    );

    final listings = <_InternshipRow>[
      _InternshipRow(
        id: 'i1',
        companyId: 'u_company1',
        title: 'Mobile App Developer Intern',
        description:
            'Work with our engineers to build and test Flutter apps used by real customers. You will join sprint meetings, fix bugs, and ship small features.',
        qualifications:
            'Currently enrolled in an IT or CS program. Basic knowledge of Dart or another OOP language.',
        preferredPrograms: const ['BS Information Technology', 'BS Computer Science'],
        skills: const ['Flutter', 'Dart', 'Git'],
        city: 'Quezon City',
        address: 'Katipunan Ave.',
        industry: 'Information Technology',
        slots: 3,
        hours: 480,
        arrangement: Arrangement.hybrid,
        deadline: now.add(const Duration(days: 20)),
        postedAt: now.subtract(const Duration(days: 3)),
      ),
      _InternshipRow(
        id: 'i2',
        companyId: 'u_company1',
        title: 'QA and Software Testing Intern',
        description:
            'Write test cases, run manual tests, and report bugs for upcoming releases.',
        qualifications: 'Attention to detail and good written communication.',
        preferredPrograms: const [
          'BS Information Technology',
          'BS Information Systems',
        ],
        skills: const ['Testing', 'Documentation'],
        city: 'Quezon City',
        address: 'Katipunan Ave.',
        industry: 'Information Technology',
        slots: 2,
        hours: 400,
        arrangement: Arrangement.onsite,
        deadline: now.add(const Duration(days: 14)),
        postedAt: now.subtract(const Duration(days: 6)),
      ),
      _InternshipRow(
        id: 'i3',
        companyId: 'u_company2',
        title: 'Social Media Marketing Intern',
        description:
            'Plan content calendars, draft posts, and help analyze campaign results for client accounts.',
        qualifications:
            'Creative mindset and familiarity with major social platforms.',
        preferredPrograms: const ['BS Marketing', 'BS Business Administration'],
        skills: const ['Content Writing', 'Canva', 'Analytics'],
        city: 'Makati',
        address: 'Ayala Ave.',
        industry: 'Marketing and Media',
        slots: 4,
        hours: 300,
        arrangement: Arrangement.hybrid,
        deadline: now.add(const Duration(days: 25)),
        postedAt: now.subtract(const Duration(days: 2)),
      ),
      _InternshipRow(
        id: 'i4',
        companyId: 'u_company2',
        title: 'Graphic Design Intern',
        description:
            'Create visual assets for campaigns under the guidance of our design lead.',
        qualifications: 'Portfolio of design work (school projects are fine).',
        preferredPrograms: const [],
        skills: const ['Figma', 'Photoshop'],
        city: 'Remote',
        industry: 'Marketing and Media',
        slots: 2,
        hours: 300,
        arrangement: Arrangement.remote,
        deadline: now.add(const Duration(days: 10)),
        postedAt: now.subtract(const Duration(days: 8)),
      ),
      _InternshipRow(
        id: 'i5',
        companyId: 'u_company2',
        title: 'HR and Admin Assistant Intern',
        description:
            'Support recruitment, onboarding, and records management for our small HR team.',
        qualifications: 'Organized, confident with spreadsheets and email.',
        preferredPrograms: const ['BS Business Administration'],
        skills: const ['Excel', 'Communication'],
        city: 'Makati',
        address: 'Ayala Ave.',
        industry: 'Business and Management',
        slots: 1,
        hours: 360,
        arrangement: Arrangement.onsite,
        deadline: now.add(const Duration(days: 30)),
        postedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    for (final item in listings) {
      _internships[item.id] = item;
    }

    // One sample application so the tracking screen is not empty on first run.
    final applied = now.subtract(const Duration(days: 4));
    final reviewed = now.subtract(const Duration(days: 1));
    _applications['a1'] = _ApplicationRow(
      id: 'a1',
      internshipId: 'i3',
      companyId: 'u_company2',
      studentId: 'u_student1',
      resumeId: 'r1',
      appliedAt: applied,
      updatedAt: reviewed,
      status: ApplicationStatus.underReview,
    );
    _statusHistory['a1'] = [
      StatusChange(
        id: 'h1',
        status: ApplicationStatus.pending,
        changedAt: applied,
        changedBy: 'u_student1',
      ),
      StatusChange(
        id: 'h2',
        status: ApplicationStatus.underReview,
        changedAt: reviewed,
        changedBy: 'u_company2',
      ),
    ];

    _notifications.add(
      AppNotification(
        id: 'n1',
        userId: 'u_student1',
        type: NotificationType.statusUpdated,
        referenceId: 'a1',
        title: 'Application under review',
        body:
            'BrightPath Marketing is now reviewing your application for Social Media Marketing Intern.',
        createdAt: reviewed,
      ),
    );
    _notifications.add(
      AppNotification(
        id: 'n2',
        userId: 'u_company2',
        type: NotificationType.newApplicant,
        referenceId: 'a1',
        title: 'New applicant',
        body: 'Maria Clara Santos applied for Social Media Marketing Intern.',
        createdAt: applied,
        read: true,
      ),
    );

    // Sample conversation so the Messages inbox is ready to explore in demo mode.
    const convId = 'u_company2_u_student1';
    final msg1At = now.subtract(const Duration(hours: 6));
    final msg2At = now.subtract(const Duration(hours: 2));
    _conversations[convId] = _ConversationRow(
      id: convId,
      companyId: 'u_company2',
      studentId: 'u_student1',
      internshipId: 'i3',
      lastMessage:
          'Hi Maria! We liked your portfolio. Are you available for a quick interview this Friday at 2 PM?',
      lastMessageSenderId: 'u_company2',
      lastMessageAt: msg2At,
      studentUnreadCount: 1,
      companyUnreadCount: 0,
      createdAt: msg1At,
    );
    _messages[convId] = [
      ChatMessage(
        id: 'm1',
        conversationId: convId,
        senderId: 'u_student1',
        text:
            'Good day! I recently submitted my application for the Social Media Marketing Intern role. Looking forward to hearing from your team.',
        sentAt: msg1At,
      ),
      ChatMessage(
        id: 'm2',
        conversationId: convId,
        senderId: 'u_company2',
        text:
            'Hi Maria! We liked your portfolio. Are you available for a quick interview this Friday at 2 PM?',
        sentAt: msg2At,
      ),
    ];
  }

  void _addAccount(String id, String email, String password, UserRole role) {
    final account = _Account(
      user: AppUser(id: id, email: email, role: role),
      password: password,
    );
    _users[id] = account;
    _usersByEmail[email.toLowerCase()] = account;
  }

  void _notify({
    required String userId,
    required NotificationType type,
    String? referenceId,
    required String title,
    required String body,
  }) {
    _notifications.insert(
      0,
      AppNotification(
        id: _id('n'),
        userId: userId,
        type: type,
        referenceId: referenceId,
        title: title,
        body: body,
        createdAt: DateTime.now(),
      ),
    );
  }

  // ------------------------------------------------------------- hydration
  StudentProfile _hydrateStudent(_StudentRow row) {
    final email = _users[row.userId]?.user.email ?? '';
    final resume =
        row.defaultResumeId == null ? null : _resumes[row.defaultResumeId!];
    return StudentProfile(
      userId: row.userId,
      firstName: row.firstName,
      middleName: row.middleName,
      lastName: row.lastName,
      suffix: row.suffix,
      email: email,
      contactNumber: row.contactNumber,
      university: row.university,
      program: row.program,
      yearLevel: row.yearLevel,
      skills: row.skills,
      preferredCity: row.preferredCity,
      defaultResumeId: row.defaultResumeId,
      defaultResume: resume,
    );
  }

  CompanyProfile _hydrateCompany(_CompanyRow row) {
    final email = _users[row.userId]?.user.email ?? '';
    final sub =
        _subscriptions[row.userId] ?? Subscription.free(row.userId);
    return CompanyProfile(
      userId: row.userId,
      companyName: row.companyName,
      email: email,
      description: row.description,
      industry: row.industry,
      city: row.city,
      address: row.address,
      contactNumber: row.contactNumber,
      verified: row.verified,
      subscription: sub,
    );
  }

  Internship _hydrateInternship(_InternshipRow row) {
    final companyName = _companies[row.companyId]?.companyName ?? '';
    return Internship(
      id: row.id,
      companyId: row.companyId,
      companyName: companyName,
      title: row.title,
      description: row.description,
      qualifications: row.qualifications,
      preferredPrograms: row.preferredPrograms,
      skills: row.skills,
      city: row.city,
      address: row.address,
      industry: row.industry,
      slots: row.slots,
      hours: row.hours,
      arrangement: row.arrangement,
      deadline: row.deadline,
      postedAt: row.postedAt,
      active: row.active,
    );
  }

  Application _hydrateApplication(_ApplicationRow row) {
    final internship = _internships[row.internshipId];
    final company = _companies[row.companyId];
    final studentRow = _students[row.studentId];
    return Application(
      id: row.id,
      internshipId: row.internshipId,
      companyId: row.companyId,
      studentId: row.studentId,
      resumeId: row.resumeId,
      appliedAt: row.appliedAt,
      updatedAt: row.updatedAt,
      status: row.status,
      history: List<StatusChange>.from(_statusHistory[row.id] ?? const []),
      internshipTitle: internship?.title ?? 'Internship',
      companyName: company?.companyName ?? 'Company',
      student: studentRow == null ? null : _hydrateStudent(studentRow),
      resume: _resumes[row.resumeId],
    );
  }

  // ------------------------------------------------------------------ auth
  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _delay();
    // Matches Firebase's enumeration protection: succeeds quietly for any valid
    // email so callers cannot probe which addresses are registered.
  }

  @override
  Future<Resume> uploadResume(String userId, Resume file) async {
    if (file.isUploaded) return file;
    final id = _id('r');
    final saved = Resume(
      id: id,
      studentId: userId,
      fileName: file.fileName,
      sizeBytes: file.sizeBytes,
      uploadedAt: DateTime.now(),
    );
    _resumes[id] = saved;
    return saved;
  }

  @override
  Future<AppUser> signIn(String email, String password) async {
    await _delay();
    final account = _usersByEmail[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AppException('Invalid email or password');
    }
    return account.user;
  }

  void _ensureEmailFree(String email) {
    if (_usersByEmail.containsKey(email.trim().toLowerCase())) {
      throw const AppException('Email already in use');
    }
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
  }) async {
    await _delay();
    _ensureEmailFree(email);
    final id = _id('u');
    final cleanEmail = email.trim();
    _addAccount(id, cleanEmail, password, UserRole.student);
    _students[id] = _StudentRow(
      userId: id,
      firstName: firstName.trim(),
      middleName: middleName.trim(),
      lastName: lastName.trim(),
      suffix: suffix.trim(),
      university: university.trim(),
      program: program,
      yearLevel: yearLevel,
    );
    return _users[id]!.user;
  }

  @override
  Future<AppUser> registerCompany({
    required String companyName,
    required String email,
    required String password,
    required String description,
    required String city,
    String address = '',
    required String industry,
  }) async {
    await _delay();
    _ensureEmailFree(email);
    final id = _id('u');
    final cleanEmail = email.trim();
    _addAccount(id, cleanEmail, password, UserRole.employer);
    _companies[id] = _CompanyRow(
      userId: id,
      companyName: companyName.trim(),
      description: description.trim(),
      industry: industry,
      city: city.trim(),
      address: address.trim(),
      verified: false,
    );
    _subscriptions[id] = Subscription(
      companyId: id,
      plan: SubscriptionPlan.free,
      updatedAt: DateTime.now(),
    );
    return _users[id]!.user;
  }

  // -------------------------------------------------------------- profiles
  @override
  Future<StudentProfile> getStudentProfile(String userId) async {
    await _delay();
    final row = _students[userId];
    if (row == null) throw const AppException('Student profile not found');
    return _hydrateStudent(row);
  }

  @override
  Future<StudentProfile> saveStudentProfile(StudentProfile profile) async {
    await _delay();
    final row = _StudentRow(
      userId: profile.userId,
      firstName: profile.firstName.trim(),
      middleName: profile.middleName.trim(),
      lastName: profile.lastName.trim(),
      suffix: profile.suffix.trim(),
      contactNumber: profile.contactNumber.trim(),
      university: profile.university.trim(),
      program: profile.program,
      yearLevel: profile.yearLevel,
      skills: normalizeSkills(profile.skills),
      preferredCity: profile.preferredCity.trim(),
      defaultResumeId: profile.defaultResumeId,
    );
    _students[profile.userId] = row;
    return _hydrateStudent(row);
  }

  @override
  Future<CompanyProfile> getCompanyProfile(String userId) async {
    await _delay();
    final row = _companies[userId];
    if (row == null) throw const AppException('Company profile not found');
    return _hydrateCompany(row);
  }

  @override
  Future<CompanyProfile> saveCompanyProfile(CompanyProfile profile) async {
    await _delay();
    final existing = _companies[profile.userId];
    final row = _CompanyRow(
      userId: profile.userId,
      companyName: profile.companyName.trim(),
      description: profile.description.trim(),
      industry: profile.industry,
      city: profile.city.trim(),
      address: profile.address.trim(),
      contactNumber: profile.contactNumber.trim(),
      verified: existing?.verified ?? profile.verified,
    );
    _companies[profile.userId] = row;
    return _hydrateCompany(row);
  }

  @override
  Future<CompanyProfile> upgradePlan(
    String companyId,
    SubscriptionPlan plan,
  ) async {
    await _delay();
    final row = _companies[companyId];
    if (row == null) throw const AppException('Company profile not found');
    _subscriptions[companyId] = Subscription(
      companyId: companyId,
      plan: plan,
      updatedAt: DateTime.now(),
    );
    return _hydrateCompany(row);
  }

  // ----------------------------------------------------------- internships
  @override
  Future<List<Internship>> getOpenInternships() async {
    await _delay();
    final open = _internships.values
        .map(_hydrateInternship)
        .where((i) => i.isOpen)
        .toList()
      ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
    return open;
  }

  @override
  Future<List<Internship>> getCompanyInternships(String companyId) async {
    await _delay();
    final list = _internships.values
        .where((i) => i.companyId == companyId)
        .map(_hydrateInternship)
        .toList()
      ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
    return list;
  }

  int _activeCount(String companyId) => _internships.values
      .where((i) => i.companyId == companyId)
      .map(_hydrateInternship)
      .where((i) => i.isOpen)
      .length;

  void _checkPlanLimit(String companyId) {
    final sub = _subscriptions[companyId] ?? Subscription.free(companyId);
    if (!sub.isPremium && _activeCount(companyId) >= AppConstants.freeListingLimit) {
      throw PlanLimitException(
        'Free accounts can keep up to ${AppConstants.freeListingLimit} active '
        'listings. Upgrade to Premium to publish more.',
      );
    }
  }

  @override
  Future<Internship> createInternship(Internship internship) async {
    await _delay();
    _checkPlanLimit(internship.companyId);
    final id = _id('i');
    final row = _InternshipRow(
      id: id,
      companyId: internship.companyId,
      title: internship.title.trim(),
      description: internship.description.trim(),
      qualifications: internship.qualifications.trim(),
      preferredPrograms: internship.preferredPrograms,
      skills: normalizeSkills(internship.skills),
      city: internship.city.trim(),
      address: internship.address.trim(),
      industry: internship.industry,
      slots: internship.slots,
      hours: internship.hours,
      arrangement: internship.arrangement,
      deadline: internship.deadline,
      postedAt: DateTime.now(),
    );
    _internships[id] = row;
    final saved = _hydrateInternship(row);
    for (final account in _users.values) {
      if (account.user.role == UserRole.student) {
        _notify(
          userId: account.user.id,
          type: NotificationType.newListing,
          referenceId: saved.id,
          title: 'New internship available',
          body: '${saved.companyName} posted ${saved.title}.',
        );
      }
    }
    return saved;
  }

  @override
  Future<Internship> updateInternship(Internship internship) async {
    await _delay();
    final existing = _internships[internship.id];
    if (existing == null) throw const AppException('Listing not found');
    final current = _hydrateInternship(existing);
    if (!current.isOpen && internship.isOpen) {
      _checkPlanLimit(current.companyId);
    }
    final updatedRow = _InternshipRow(
      id: existing.id,
      companyId: existing.companyId,
      title: internship.title.trim(),
      description: internship.description.trim(),
      qualifications: internship.qualifications.trim(),
      preferredPrograms: internship.preferredPrograms,
      skills: normalizeSkills(internship.skills),
      city: internship.city.trim(),
      address: internship.address.trim(),
      industry: internship.industry,
      slots: internship.slots,
      hours: internship.hours,
      arrangement: internship.arrangement,
      deadline: internship.deadline,
      postedAt: existing.postedAt,
      active: internship.active,
    );
    _internships[existing.id] = updatedRow;
    return _hydrateInternship(updatedRow);
  }

  @override
  Future<void> deleteInternship(String internshipId) async {
    await _delay();
    if (!_internships.containsKey(internshipId)) {
      throw const AppException('Listing not found');
    }
    _internships.remove(internshipId);
  }

  @override
  Future<Internship> setInternshipActive(String internshipId, bool active) async {
    await _delay();
    final row = _internships[internshipId];
    if (row == null) throw const AppException('Listing not found');
    final current = _hydrateInternship(row);
    if (active && !current.isOpen) {
      if (current.isExpired) {
        throw const AppException(
          'This listing is past its deadline and cannot be reopened.',
        );
      }
      _checkPlanLimit(current.companyId);
    }
    final updatedRow = row.copyWith(active: active);
    _internships[internshipId] = updatedRow;
    return _hydrateInternship(updatedRow);
  }

  // ---------------------------------------------------------- applications
  @override
  Future<Application> submitApplication({
    required Internship internship,
    required StudentProfile student,
    required Resume resume,
  }) async {
    await _delay();
    final liveRow = _internships[internship.id];
    if (liveRow == null || !_hydrateInternship(liveRow).isOpen) {
      throw const AppException(
        'This internship is no longer accepting applications.',
      );
    }
    final duplicate = _applications.values.any(
      (a) => a.internshipId == internship.id && a.studentId == student.userId,
    );
    if (duplicate) throw const AppException('You have already applied');

    final now = DateTime.now();
    final id = '${internship.id}_${student.userId}';
    final row = _ApplicationRow(
      id: id,
      internshipId: internship.id,
      companyId: internship.companyId,
      studentId: student.userId,
      resumeId: resume.id,
      appliedAt: now,
      updatedAt: now,
      status: ApplicationStatus.pending,
    );
    _applications[id] = row;
    _statusHistory[id] = [
      StatusChange(
        id: _id('h'),
        status: ApplicationStatus.pending,
        changedAt: now,
        changedBy: student.userId,
      ),
    ];

    _notify(
      userId: internship.companyId,
      type: NotificationType.newApplicant,
      referenceId: id,
      title: 'New applicant',
      body: '${student.fullName} applied for ${liveRow.title}.',
    );
    return _hydrateApplication(row);
  }

  @override
  Future<List<Application>> getStudentApplications(String studentId) async {
    await _delay();
    return _applications.values
        .where((a) => a.studentId == studentId)
        .map(_hydrateApplication)
        .toList()
      ..sort((a, b) => b.lastUpdate.compareTo(a.lastUpdate));
  }

  @override
  Future<List<Application>> getCompanyApplications(String companyId) async {
    await _delay();
    return _applications.values
        .where((a) => a.companyId == companyId)
        .map(_hydrateApplication)
        .toList()
      ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
  }

  @override
  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status,
  ) async {
    await _delay();
    final row = _applications[applicationId];
    if (row == null) throw const AppException('Application not found');
    if (row.status == status) return _hydrateApplication(row);

    final now = DateTime.now();
    final updatedRow = row.copyWith(status: status, updatedAt: now);
    _applications[applicationId] = updatedRow;
    _statusHistory.putIfAbsent(applicationId, () => []).add(
          StatusChange(
            id: _id('h'),
            status: status,
            changedAt: now,
            changedBy: row.companyId,
          ),
        );

    final hydrated = _hydrateApplication(updatedRow);
    _notify(
      userId: hydrated.studentId,
      type: NotificationType.statusUpdated,
      referenceId: hydrated.id,
      title: 'Application ${status.label.toLowerCase()}',
      body: '${hydrated.companyName} updated your application for '
          '${hydrated.internshipTitle} to ${status.label}.',
    );
    return hydrated;
  }

  // --------------------------------------------------------- notifications
  @override
  Future<List<AppNotification>> getNotifications(String userId) async {
    await _delay();
    return _notifications.where((n) => n.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index >= 0) _notifications[index] = _notifications[index].markRead();
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    for (var i = 0; i < _notifications.length; i++) {
      if (_notifications[i].userId == userId) {
        _notifications[i] = _notifications[i].markRead();
      }
    }
  }

  // ------------------------------------------------------------------ chat
  ChatConversation _hydrateConversation(_ConversationRow row) {
    final company = _companies[row.companyId];
    final student = _students[row.studentId];
    final internship =
        row.internshipId == null ? null : _internships[row.internshipId!];
    final studentProfile = student == null ? null : _hydrateStudent(student);
    return ChatConversation(
      id: row.id,
      companyId: row.companyId,
      studentId: row.studentId,
      internshipId: row.internshipId,
      lastMessage: row.lastMessage,
      lastMessageSenderId: row.lastMessageSenderId,
      lastMessageAt: row.lastMessageAt,
      studentUnreadCount: row.studentUnreadCount,
      companyUnreadCount: row.companyUnreadCount,
      createdAt: row.createdAt,
      companyName: company?.companyName ?? 'Company',
      studentName: studentProfile?.fullName ?? 'Student',
      studentInitials: studentProfile?.initials ?? '?',
      internshipTitle: internship?.title,
    );
  }

  @override
  Future<List<ChatConversation>> getConversations(
    String userId,
    UserRole role,
  ) async {
    await _delay();
    return _conversations.values
        .where((c) => role == UserRole.student
            ? c.studentId == userId
            : c.companyId == userId)
        .map(_hydrateConversation)
        .toList()
      ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
  }

  @override
  Future<ChatConversation> openConversation({
    required String companyId,
    required String studentId,
    String? internshipId,
  }) async {
    await _delay();
    final id = '${companyId}_$studentId';
    final existing = _conversations[id];
    if (existing == null) {
      final now = DateTime.now();
      final row = _ConversationRow(
        id: id,
        companyId: companyId,
        studentId: studentId,
        internshipId: internshipId,
        lastMessage: '',
        lastMessageSenderId: '',
        lastMessageAt: now,
        createdAt: now,
      );
      _conversations[id] = row;
      _messages.putIfAbsent(id, () => []);
      return _hydrateConversation(row);
    }
    if (internshipId != null &&
        internshipId.isNotEmpty &&
        existing.internshipId != internshipId) {
      final updated = existing.copyWith(internshipId: internshipId);
      _conversations[id] = updated;
      return _hydrateConversation(updated);
    }
    return _hydrateConversation(existing);
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) async* {
    yield List<ChatMessage>.from(_messages[conversationId] ?? const []);
    await for (final changedId in _chatChanges.stream) {
      if (changedId == conversationId) {
        yield List<ChatMessage>.from(_messages[conversationId] ?? const []);
      }
    }
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required UserRole senderRole,
    required String text,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) throw const AppException('Please enter a message.');
    final existing = _conversations[conversationId];
    if (existing == null) {
      throw const AppException('Conversation not found.');
    }
    final now = DateTime.now();
    final msg = ChatMessage(
      id: _id('m'),
      conversationId: conversationId,
      senderId: senderId,
      text: clean,
      sentAt: now,
    );
    _messages.putIfAbsent(conversationId, () => []).add(msg);
    _conversations[conversationId] = existing.copyWith(
      lastMessage: clean,
      lastMessageSenderId: senderId,
      lastMessageAt: now,
      studentUnreadCount: senderRole == UserRole.employer
          ? existing.studentUnreadCount + 1
          : existing.studentUnreadCount,
      companyUnreadCount: senderRole == UserRole.student
          ? existing.companyUnreadCount + 1
          : existing.companyUnreadCount,
    );
    _chatChanges.add(conversationId);
    return msg;
  }

  @override
  Future<void> markConversationRead(
    String conversationId,
    UserRole readerRole,
  ) async {
    final existing = _conversations[conversationId];
    if (existing == null) return;
    _conversations[conversationId] = existing.copyWith(
      studentUnreadCount:
          readerRole == UserRole.student ? 0 : existing.studentUnreadCount,
      companyUnreadCount:
          readerRole == UserRole.employer ? 0 : existing.companyUnreadCount,
    );
  }
}

class _Account {
  final AppUser user;
  final String password;

  const _Account({required this.user, required this.password});
}

class _StudentRow {
  final String userId;
  final String firstName;
  final String middleName;
  final String lastName;
  final String suffix;
  final String contactNumber;
  final String university;
  final String program;
  final int yearLevel;
  final List<String> skills;
  final String preferredCity;
  final String? defaultResumeId;

  const _StudentRow({
    required this.userId,
    required this.firstName,
    this.middleName = '',
    required this.lastName,
    this.suffix = '',
    this.contactNumber = '',
    required this.university,
    required this.program,
    required this.yearLevel,
    this.skills = const [],
    this.preferredCity = '',
    this.defaultResumeId,
  });
}

class _CompanyRow {
  final String userId;
  final String companyName;
  final String description;
  final String industry;
  final String city;
  final String address;
  final String contactNumber;
  final bool verified;

  const _CompanyRow({
    required this.userId,
    required this.companyName,
    required this.description,
    required this.industry,
    required this.city,
    this.address = '',
    this.contactNumber = '',
    this.verified = false,
  });
}

class _InternshipRow {
  final String id;
  final String companyId;
  final String title;
  final String description;
  final String qualifications;
  final List<String> preferredPrograms;
  final List<String> skills;
  final String city;
  final String address;
  final String industry;
  final int slots;
  final int hours;
  final Arrangement arrangement;
  final DateTime deadline;
  final DateTime postedAt;
  final bool active;

  const _InternshipRow({
    required this.id,
    required this.companyId,
    required this.title,
    required this.description,
    required this.qualifications,
    required this.preferredPrograms,
    required this.skills,
    required this.city,
    this.address = '',
    required this.industry,
    required this.slots,
    required this.hours,
    required this.arrangement,
    required this.deadline,
    required this.postedAt,
    this.active = true,
  });

  _InternshipRow copyWith({bool? active}) => _InternshipRow(
        id: id,
        companyId: companyId,
        title: title,
        description: description,
        qualifications: qualifications,
        preferredPrograms: preferredPrograms,
        skills: skills,
        city: city,
        address: address,
        industry: industry,
        slots: slots,
        hours: hours,
        arrangement: arrangement,
        deadline: deadline,
        postedAt: postedAt,
        active: active ?? this.active,
      );
}

class _ApplicationRow {
  final String id;
  final String internshipId;
  final String companyId;
  final String studentId;
  final String resumeId;
  final DateTime appliedAt;
  final DateTime updatedAt;
  final ApplicationStatus status;

  const _ApplicationRow({
    required this.id,
    required this.internshipId,
    required this.companyId,
    required this.studentId,
    required this.resumeId,
    required this.appliedAt,
    required this.updatedAt,
    required this.status,
  });

  _ApplicationRow copyWith({
    ApplicationStatus? status,
    DateTime? updatedAt,
  }) =>
      _ApplicationRow(
        id: id,
        internshipId: internshipId,
        companyId: companyId,
        studentId: studentId,
        resumeId: resumeId,
        appliedAt: appliedAt,
        updatedAt: updatedAt ?? this.updatedAt,
        status: status ?? this.status,
      );
}

class _ConversationRow {
  final String id;
  final String companyId;
  final String studentId;
  final String? internshipId;
  final String lastMessage;
  final String lastMessageSenderId;
  final DateTime lastMessageAt;
  final int studentUnreadCount;
  final int companyUnreadCount;
  final DateTime createdAt;

  const _ConversationRow({
    required this.id,
    required this.companyId,
    required this.studentId,
    this.internshipId,
    required this.lastMessage,
    required this.lastMessageSenderId,
    required this.lastMessageAt,
    this.studentUnreadCount = 0,
    this.companyUnreadCount = 0,
    required this.createdAt,
  });

  _ConversationRow copyWith({
    String? internshipId,
    String? lastMessage,
    String? lastMessageSenderId,
    DateTime? lastMessageAt,
    int? studentUnreadCount,
    int? companyUnreadCount,
  }) =>
      _ConversationRow(
        id: id,
        companyId: companyId,
        studentId: studentId,
        internshipId: internshipId ?? this.internshipId,
        lastMessage: lastMessage ?? this.lastMessage,
        lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
        lastMessageAt: lastMessageAt ?? this.lastMessageAt,
        studentUnreadCount: studentUnreadCount ?? this.studentUnreadCount,
        companyUnreadCount: companyUnreadCount ?? this.companyUnreadCount,
        createdAt: createdAt,
      );
}
