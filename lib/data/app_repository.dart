import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/application.dart';
import '../models/company_profile.dart';
import '../models/internship.dart';
import '../models/student_profile.dart';

class AppException implements Exception {
  final String message;
  const AppException(this.message);

  @override
  String toString() => message;
}

/// Thrown when a free employer account reaches its listing limit.
class PlanLimitException extends AppException {
  const PlanLimitException(super.message);
}

/// The single place the app talks to for data.
///
/// Implemented by [FirebaseRepository] (real backend) and [MockRepository]
/// (offline demo data, used with `--dart-define=USE_MOCK=true`).
abstract class AppRepository {
  // Auth
  /// The signed-in user from a previous session, or null.
  Future<AppUser?> currentUser();
  Future<void> signOut();
  Future<AppUser> signIn(String email, String password);
  Future<AppUser> registerStudent({
    required String fullName,
    required String email,
    required String password,
    required String university,
    required String course,
    required String yearLevel,
  });
  Future<AppUser> registerCompany({
    required String companyName,
    required String email,
    required String password,
    required String description,
    required String location,
    required String industry,
  });

  // Profiles
  Future<StudentProfile> getStudentProfile(String userId);
  Future<StudentProfile> saveStudentProfile(StudentProfile profile);
  Future<CompanyProfile> getCompanyProfile(String userId);
  Future<CompanyProfile> saveCompanyProfile(CompanyProfile profile);
  Future<CompanyProfile> upgradePlan(String companyId, SubscriptionPlan plan);

  /// Hosts the resume file and returns it with a download [ResumeFile.url].
  Future<ResumeFile> uploadResume(String userId, ResumeFile file);

  // Internships
  Future<List<Internship>> getOpenInternships();
  Future<List<Internship>> getCompanyInternships(String companyId);
  Future<Internship> createInternship(Internship internship);
  Future<Internship> setInternshipActive(String internshipId, bool active);

  // Applications
  Future<Application> submitApplication({
    required Internship internship,
    required StudentProfile student,
    required ResumeFile resume,
  });
  Future<List<Application>> getStudentApplications(String studentId);
  Future<List<Application>> getCompanyApplications(String companyId);
  Future<Application> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status,
  );

  // Notifications
  Future<List<AppNotification>> getNotifications(String userId);
  Future<void> markNotificationRead(String notificationId);
  Future<void> markAllNotificationsRead(String userId);
}
