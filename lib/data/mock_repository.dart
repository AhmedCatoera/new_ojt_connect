import '../core/constants.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/application.dart';
import '../models/company_profile.dart';
import '../models/internship.dart';
import '../models/student_profile.dart';
import 'app_repository.dart';

/// In-memory implementation with demo data. Data resets when the app restarts.
///
/// Demo accounts:
///   student@demo.com  / password123   (Student)
///   company@demo.com  / password123   (Employer, free plan)
///   premium@demo.com  / password123   (Employer, premium plan)
class MockRepository implements AppRepository {
  final Map<String, _Account> _accounts = {};
  final Map<String, StudentProfile> _students = {};
  final Map<String, CompanyProfile> _companies = {};
  final List<Internship> _internships = [];
  final List<Application> _applications = [];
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
    _students['u_student1'] = const StudentProfile(
      userId: 'u_student1',
      fullName: 'Maria Santos',
      email: 'student@demo.com',
      contact: '0917 123 4567',
      university: 'University of the Philippines',
      course: 'BS Information Technology',
      yearLevel: '4th Year',
      skills: ['Flutter', 'Dart', 'SQL', 'UI Design'],
      preferredLocation: 'Quezon City',
      resume: ResumeFile(name: 'Maria_Santos_Resume.pdf', sizeBytes: 182400),
    );

    _addAccount('u_company1', 'company@demo.com', 'password123', UserRole.employer);
    _companies['u_company1'] = const CompanyProfile(
      userId: 'u_company1',
      companyName: 'TechNova Solutions',
      email: 'company@demo.com',
      description:
          'A software startup building mobile and web products for local businesses.',
      industry: 'Information Technology',
      location: 'Quezon City',
      contact: '02 8123 4567',
      verified: true,
      plan: SubscriptionPlan.free,
    );

    _addAccount('u_company2', 'premium@demo.com', 'password123', UserRole.employer);
    _companies['u_company2'] = const CompanyProfile(
      userId: 'u_company2',
      companyName: 'BrightPath Marketing',
      email: 'premium@demo.com',
      description:
          'A marketing and media agency that regularly welcomes student interns.',
      industry: 'Marketing and Media',
      location: 'Makati',
      contact: '02 8765 4321',
      verified: true,
      plan: SubscriptionPlan.premium,
    );

    final list = <Internship>[
      Internship(
        id: 'i1',
        companyId: 'u_company1',
        companyName: 'TechNova Solutions',
        title: 'Mobile App Developer Intern',
        description:
            'Work with our engineers to build and test Flutter apps used by real customers. You will join sprint meetings, fix bugs, and ship small features.',
        qualifications:
            'Currently enrolled in an IT or CS program. Basic knowledge of Dart or another OOP language.',
        preferredPrograms: ['BS Information Technology', 'BS Computer Science'],
        skills: ['Flutter', 'Dart', 'Git'],
        location: 'Quezon City',
        industry: 'Information Technology',
        slots: 3,
        hours: 480,
        arrangement: Arrangement.hybrid,
        deadline: now.add(const Duration(days: 20)),
        postedAt: now.subtract(const Duration(days: 3)),
      ),
      Internship(
        id: 'i2',
        companyId: 'u_company1',
        companyName: 'TechNova Solutions',
        title: 'QA and Software Testing Intern',
        description:
            'Write test cases, run manual tests, and report bugs for upcoming releases.',
        qualifications: 'Attention to detail and good written communication.',
        preferredPrograms: ['BS Information Technology', 'BS Information Systems'],
        skills: ['Testing', 'Documentation'],
        location: 'Quezon City',
        industry: 'Information Technology',
        slots: 2,
        hours: 400,
        arrangement: Arrangement.onsite,
        deadline: now.add(const Duration(days: 14)),
        postedAt: now.subtract(const Duration(days: 6)),
      ),
      Internship(
        id: 'i3',
        companyId: 'u_company2',
        companyName: 'BrightPath Marketing',
        title: 'Social Media Marketing Intern',
        description:
            'Plan content calendars, draft posts, and help analyze campaign results for client accounts.',
        qualifications: 'Creative mindset and familiarity with major social platforms.',
        preferredPrograms: ['BS Marketing', 'BS Business Administration'],
        skills: ['Content Writing', 'Canva', 'Analytics'],
        location: 'Makati',
        industry: 'Marketing and Media',
        slots: 4,
        hours: 300,
        arrangement: Arrangement.hybrid,
        deadline: now.add(const Duration(days: 25)),
        postedAt: now.subtract(const Duration(days: 2)),
      ),
      Internship(
        id: 'i4',
        companyId: 'u_company2',
        companyName: 'BrightPath Marketing',
        title: 'Graphic Design Intern',
        description:
            'Create visual assets for campaigns under the guidance of our design lead.',
        qualifications: 'Portfolio of design work (school projects are fine).',
        preferredPrograms: [],
        skills: ['Figma', 'Photoshop'],
        location: 'Remote',
        industry: 'Marketing and Media',
        slots: 2,
        hours: 300,
        arrangement: Arrangement.remote,
        deadline: now.add(const Duration(days: 10)),
        postedAt: now.subtract(const Duration(days: 8)),
      ),
      Internship(
        id: 'i5',
        companyId: 'u_company2',
        companyName: 'BrightPath Marketing',
        title: 'HR and Admin Assistant Intern',
        description:
            'Support recruitment, onboarding, and records management for our small HR team.',
        qualifications: 'Organized, confident with spreadsheets and email.',
        preferredPrograms: ['BS Business Administration'],
        skills: ['Excel', 'Communication'],
        location: 'Makati',
        industry: 'Business and Management',
        slots: 1,
        hours: 360,
        arrangement: Arrangement.onsite,
        deadline: now.add(const Duration(days: 30)),
        postedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    _internships.addAll(list);

    // One sample application so the tracking screen is not empty on first run.
    final applied = now.subtract(const Duration(days: 4));
    _applications.add(
      Application(
        id: 'a1',
        internshipId: 'i3',
        internshipTitle: 'Social Media Marketing Intern',
        companyId: 'u_company2',
        companyName: 'BrightPath Marketing',
        studentId: 'u_student1',
        studentName: 'Maria Santos',
        studentUniversity: 'University of the Philippines',
        studentCourse: 'BS Information Technology',
        studentYearLevel: '4th Year',
        resumeName: 'Maria_Santos_Resume.pdf',
        appliedAt: applied,
        status: ApplicationStatus.underReview,
        history: [
          StatusChange(status: ApplicationStatus.pending, at: applied),
          StatusChange(
            status: ApplicationStatus.underReview,
            at: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
    );
    _notifications.add(
      AppNotification(
        id: 'n1',
        userId: 'u_student1',
        title: 'Application under review',
        body:
            'BrightPath Marketing is now reviewing your application for Social Media Marketing Intern.',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    );
    _notifications.add(
      AppNotification(
        id: 'n2',
        userId: 'u_company2',
        title: 'New applicant',
        body: 'Maria Santos applied for Social Media Marketing Intern.',
        createdAt: applied,
        read: true,
      ),
    );
  }

  void _addAccount(String id, String email, String password, UserRole role) {
    _accounts[email.toLowerCase()] = _Account(
      user: AppUser(id: id, email: email, role: role),
      password: password,
    );
  }

  void _notify(String userId, String title, String body) {
    _notifications.insert(
      0,
      AppNotification(
        id: _id('n'),
        userId: userId,
        title: title,
        body: body,
        createdAt: DateTime.now(),
      ),
    );
  }

  // ------------------------------------------------------------------ auth
  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<ResumeFile> uploadResume(String userId, ResumeFile file) async {
    return ResumeFile(name: file.name, sizeBytes: file.sizeBytes);
  }

  @override
  Future<AppUser> signIn(String email, String password) async {
    await _delay();
    final account = _accounts[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AppException('Invalid email or password');
    }
    return account.user;
  }

  void _ensureEmailFree(String email) {
    if (_accounts.containsKey(email.trim().toLowerCase())) {
      throw const AppException('Email already in use');
    }
  }

  @override
  Future<AppUser> registerStudent({
    required String fullName,
    required String email,
    required String password,
    required String university,
    required String course,
    required String yearLevel,
  }) async {
    await _delay();
    _ensureEmailFree(email);
    final id = _id('u');
    final cleanEmail = email.trim();
    _addAccount(id, cleanEmail, password, UserRole.student);
    _students[id] = StudentProfile(
      userId: id,
      fullName: fullName.trim(),
      email: cleanEmail,
      university: university.trim(),
      course: course,
      yearLevel: yearLevel,
    );
    return _accounts[cleanEmail.toLowerCase()]!.user;
  }

  @override
  Future<AppUser> registerCompany({
    required String companyName,
    required String email,
    required String password,
    required String description,
    required String location,
    required String industry,
  }) async {
    await _delay();
    _ensureEmailFree(email);
    final id = _id('u');
    final cleanEmail = email.trim();
    _addAccount(id, cleanEmail, password, UserRole.employer);
    _companies[id] = CompanyProfile(
      userId: id,
      companyName: companyName.trim(),
      email: cleanEmail,
      description: description.trim(),
      industry: industry,
      location: location.trim(),
      verified: false,
    );
    return _accounts[cleanEmail.toLowerCase()]!.user;
  }

  // -------------------------------------------------------------- profiles
  @override
  Future<StudentProfile> getStudentProfile(String userId) async {
    await _delay();
    final p = _students[userId];
    if (p == null) throw const AppException('Student profile not found');
    return p;
  }

  @override
  Future<StudentProfile> saveStudentProfile(StudentProfile profile) async {
    await _delay();
    _students[profile.userId] = profile;
    return profile;
  }

  @override
  Future<CompanyProfile> getCompanyProfile(String userId) async {
    await _delay();
    final p = _companies[userId];
    if (p == null) throw const AppException('Company profile not found');
    return p;
  }

  @override
  Future<CompanyProfile> saveCompanyProfile(CompanyProfile profile) async {
    await _delay();
    _companies[profile.userId] = profile;
    return profile;
  }

  @override
  Future<CompanyProfile> upgradePlan(
    String companyId,
    SubscriptionPlan plan,
  ) async {
    await _delay();
    final current = _companies[companyId];
    if (current == null) throw const AppException('Company profile not found');
    final updated = current.copyWith(plan: plan);
    _companies[companyId] = updated;
    return updated;
  }

  // ----------------------------------------------------------- internships
  @override
  Future<List<Internship>> getOpenInternships() async {
    await _delay();
    final open = _internships.where((i) => i.isOpen).toList()
      ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
    return open;
  }

  @override
  Future<List<Internship>> getCompanyInternships(String companyId) async {
    await _delay();
    final list = _internships.where((i) => i.companyId == companyId).toList()
      ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
    return list;
  }

  int _activeCount(String companyId) =>
      _internships.where((i) => i.companyId == companyId && i.isOpen).length;

  void _checkPlanLimit(String companyId) {
    final company = _companies[companyId];
    if (company != null &&
        !company.isPremium &&
        _activeCount(companyId) >= AppConstants.freeListingLimit) {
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
    final saved = Internship(
      id: _id('i'),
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
      postedAt: DateTime.now(),
    );
    _internships.add(saved);
    for (final account in _accounts.values) {
      if (account.user.role == UserRole.student) {
        _notify(
          account.user.id,
          'New internship available',
          '${saved.companyName} posted ${saved.title}.',
        );
      }
    }
    return saved;
  }

  @override
  Future<Internship> setInternshipActive(String internshipId, bool active) async {
    await _delay();
    final index = _internships.indexWhere((i) => i.id == internshipId);
    if (index < 0) throw const AppException('Listing not found');
    final current = _internships[index];
    if (active && !current.isOpen) {
      if (current.isExpired) {
        throw const AppException(
          'This listing is past its deadline and cannot be reopened.',
        );
      }
      _checkPlanLimit(current.companyId);
    }
    final updated = current.copyWith(active: active);
    _internships[index] = updated;
    return updated;
  }

  // ---------------------------------------------------------- applications
  @override
  Future<Application> submitApplication({
    required Internship internship,
    required StudentProfile student,
    required ResumeFile resume,
  }) async {
    await _delay();
    final duplicate = _applications.any(
      (a) => a.internshipId == internship.id && a.studentId == student.userId,
    );
    if (duplicate) throw const AppException('You have already applied');
    if (!internship.isOpen) {
      throw const AppException('This internship is no longer accepting applications.');
    }
    final now = DateTime.now();
    final app = Application(
      id: _id('a'),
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
      appliedAt: now,
      status: ApplicationStatus.pending,
      history: [StatusChange(status: ApplicationStatus.pending, at: now)],
    );
    _applications.add(app);
    _notify(
      internship.companyId,
      'New applicant',
      '${student.fullName} applied for ${internship.title}.',
    );
    return app;
  }

  @override
  Future<List<Application>> getStudentApplications(String studentId) async {
    await _delay();
    return _applications.where((a) => a.studentId == studentId).toList()
      ..sort((a, b) => b.lastUpdate.compareTo(a.lastUpdate));
  }

  @override
  Future<List<Application>> getCompanyApplications(String companyId) async {
    await _delay();
    return _applications.where((a) => a.companyId == companyId).toList()
      ..sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
  }

  @override
  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status,
  ) async {
    await _delay();
    final index = _applications.indexWhere((a) => a.id == applicationId);
    if (index < 0) throw const AppException('Application not found');
    final current = _applications[index];
    if (current.status == status) return current;
    final updated = current.withStatus(status);
    _applications[index] = updated;
    _notify(
      updated.studentId,
      'Application ${status.label.toLowerCase()}',
      '${updated.companyName} updated your application for '
          '${updated.internshipTitle} to ${status.label}.',
    );
    return updated;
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
}

class _Account {
  final AppUser user;
  final String password;

  const _Account({required this.user, required this.password});
}
