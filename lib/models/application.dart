import 'resume.dart';
import 'student_profile.dart';

enum ApplicationStatus { pending, underReview, interview, accepted, rejected }

extension ApplicationStatusInfo on ApplicationStatus {
  String get label {
    switch (this) {
      case ApplicationStatus.pending:
        return 'Pending';
      case ApplicationStatus.underReview:
        return 'Under Review';
      case ApplicationStatus.interview:
        return 'Interview';
      case ApplicationStatus.accepted:
        return 'Accepted';
      case ApplicationStatus.rejected:
        return 'Rejected';
    }
  }

  String get description {
    switch (this) {
      case ApplicationStatus.pending:
        return 'Submitted and waiting for company review.';
      case ApplicationStatus.underReview:
        return 'The company is evaluating the application.';
      case ApplicationStatus.interview:
        return 'Selected for an interview or further assessment.';
      case ApplicationStatus.accepted:
        return 'Accepted for the internship position.';
      case ApplicationStatus.rejected:
        return 'The company will not proceed with this application.';
    }
  }
}

/// Normalized status transition stored in
/// `applications/{applicationId}/status_history/{id}`.
class StatusChange {
  final String id;
  final ApplicationStatus status;
  final DateTime changedAt;
  final String changedBy;

  const StatusChange({
    this.id = '',
    required this.status,
    required this.changedAt,
    this.changedBy = '',
  });
}

/// Normalized application record stored in `applications/{internshipId_studentId}`.
///
/// Only foreign keys (`internshipId`, `companyId`, `studentId`, `resumeId`),
/// `status`, `appliedAt`, and `updatedAt` are stored on the document.
/// [internshipTitle], [companyName], [student], [resume], and [history] are
/// hydrated by the repository from their source collections/subcollection.
class Application {
  final String id;
  final String internshipId;
  final String companyId;
  final String studentId;
  final String resumeId;
  final DateTime appliedAt;
  final DateTime updatedAt;
  final ApplicationStatus status;

  /// Hydrated from `applications/{id}/status_history`.
  final List<StatusChange> history;

  /// Hydrated from `internships/{internshipId}` (not stored in `applications`).
  final String internshipTitle;

  /// Hydrated from `companies/{companyId}` (not stored in `applications`).
  final String companyName;

  /// Hydrated from `students/{studentId}` + `users/{studentId}`.
  final StudentProfile? student;

  /// Hydrated from `resumes/{resumeId}`.
  final Resume? resume;

  const Application({
    required this.id,
    required this.internshipId,
    required this.companyId,
    required this.studentId,
    required this.resumeId,
    required this.appliedAt,
    required this.updatedAt,
    required this.status,
    required this.history,
    required this.internshipTitle,
    required this.companyName,
    this.student,
    this.resume,
  });

  String get studentName => student?.fullName ?? 'Unknown Student';
  String get studentInitials => student?.initials ?? '?';
  String get studentUniversity => student?.university ?? '';
  String get studentProgram => student?.program ?? '';
  int get studentYearLevel => student?.yearLevel ?? 0;
  String get studentYearLevelLabel => student?.yearLevelLabel ?? '';
  String get resumeName => resume?.fileName ?? 'No resume';
  String? get resumeUrl => resume?.url;

  DateTime get lastUpdate => history.isEmpty ? updatedAt : history.last.changedAt;

  Application withStatus(
    ApplicationStatus next, {
    required String changedBy,
    DateTime? at,
    String eventId = '',
  }) {
    final now = at ?? DateTime.now();
    return Application(
      id: id,
      internshipId: internshipId,
      companyId: companyId,
      studentId: studentId,
      resumeId: resumeId,
      appliedAt: appliedAt,
      updatedAt: now,
      status: next,
      history: [
        ...history,
        StatusChange(
          id: eventId,
          status: next,
          changedAt: now,
          changedBy: changedBy,
        ),
      ],
      internshipTitle: internshipTitle,
      companyName: companyName,
      student: student,
      resume: resume,
    );
  }
}
