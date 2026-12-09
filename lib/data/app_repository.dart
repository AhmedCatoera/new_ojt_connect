import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/application.dart';
import '../models/chat.dart';
import '../models/company_profile.dart';
import '../models/internship.dart';
import '../models/resume.dart';
import '../models/student_profile.dart';
import '../models/subscription.dart';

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
  Future<void> sendPasswordResetEmail(String email);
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
  });
  Future<AppUser> registerCompany({
    required String companyName,
    required String email,
    required String password,
    required String description,
    required String city,
    String address = '',
    required String industry,
  });

  // Profiles & subscriptions
  Future<StudentProfile> getStudentProfile(String userId);
  Future<StudentProfile> saveStudentProfile(StudentProfile profile);
  Future<CompanyProfile> getCompanyProfile(String userId);
  Future<CompanyProfile> saveCompanyProfile(CompanyProfile profile);
  Future<CompanyProfile> upgradePlan(String companyId, SubscriptionPlan plan);

  /// Hosts the resume file and saves a normalized record in `resumes/{id}`.
  Future<Resume> uploadResume(String userId, Resume file);

  // Internships
  Future<List<Internship>> getOpenInternships();
  Future<List<Internship>> getCompanyInternships(String companyId);
  Future<Internship> createInternship(Internship internship);
  Future<Internship> updateInternship(Internship internship);
  Future<void> deleteInternship(String internshipId);
  Future<Internship> setInternshipActive(String internshipId, bool active);

  // Applications
  Future<Application> submitApplication({
    required Internship internship,
    required StudentProfile student,
    required Resume resume,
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

  // Chat / Messaging
  Future<List<ChatConversation>> getConversations(String userId, UserRole role);
  Future<ChatConversation> openConversation({
    required String companyId,
    required String studentId,
    String? internshipId,
  });
  Stream<List<ChatMessage>> watchMessages(String conversationId);
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required UserRole senderRole,
    required String text,
  });
  Future<void> markConversationRead(String conversationId, UserRole readerRole);
}
