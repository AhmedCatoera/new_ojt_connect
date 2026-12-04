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

class StatusChange {
  final ApplicationStatus status;
  final DateTime at;

  const StatusChange({required this.status, required this.at});
}

class Application {
  final String id;
  final String internshipId;
  final String internshipTitle;
  final String companyId;
  final String companyName;
  final String studentId;
  final String studentName;
  final String studentUniversity;
  final String studentCourse;
  final String studentYearLevel;
  final String resumeName;
  final String? resumeUrl;
  final DateTime appliedAt;
  final ApplicationStatus status;
  final List<StatusChange> history;

  const Application({
    required this.id,
    required this.internshipId,
    required this.internshipTitle,
    required this.companyId,
    required this.companyName,
    required this.studentId,
    required this.studentName,
    required this.studentUniversity,
    required this.studentCourse,
    required this.studentYearLevel,
    required this.resumeName,
    this.resumeUrl,
    required this.appliedAt,
    required this.status,
    required this.history,
  });

  DateTime get lastUpdate => history.isEmpty ? appliedAt : history.last.at;

  Application withStatus(ApplicationStatus next) {
    return Application(
      id: id,
      internshipId: internshipId,
      internshipTitle: internshipTitle,
      companyId: companyId,
      companyName: companyName,
      studentId: studentId,
      studentName: studentName,
      studentUniversity: studentUniversity,
      studentCourse: studentCourse,
      studentYearLevel: studentYearLevel,
      resumeName: resumeName,
      resumeUrl: resumeUrl,
      appliedAt: appliedAt,
      status: next,
      history: [...history, StatusChange(status: next, at: DateTime.now())],
    );
  }
}
