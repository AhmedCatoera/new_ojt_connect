import '../core/format.dart';
import 'resume.dart';

/// Normalized student record stored in `students/{uid}`.
///
/// [email] is hydrated from `users/{uid}` and [defaultResume] from
/// `resumes/{defaultResumeId}` — neither is duplicated inside `students/{uid}`.
class StudentProfile {
  final String userId;
  final String firstName;
  final String middleName;
  final String lastName;
  final String suffix;

  /// Hydrated from `users/{uid}` (not stored in `students/{uid}`).
  final String email;

  final String contactNumber;
  final String university;
  final String program;

  /// Normalized numeric year level (1–5).
  final int yearLevel;

  final List<String> skills;
  final String preferredCity;

  /// Foreign key to `resumes/{defaultResumeId}`.
  final String? defaultResumeId;

  /// Hydrated from `resumes/{defaultResumeId}` (not stored in `students/{uid}`).
  final Resume? defaultResume;

  const StudentProfile({
    required this.userId,
    required this.firstName,
    this.middleName = '',
    required this.lastName,
    this.suffix = '',
    required this.email,
    this.contactNumber = '',
    required this.university,
    required this.program,
    required this.yearLevel,
    this.skills = const [],
    this.preferredCity = '',
    this.defaultResumeId,
    this.defaultResume,
  });

  String get fullName => formatFullName(
        firstName: firstName,
        middleName: middleName,
        lastName: lastName,
        suffix: suffix,
      );

  String get shortName => firstName.trim().isNotEmpty ? firstName.trim() : fullName;

  String get initials => formatInitials(firstName, lastName);

  String get yearLevelLabel => formatYearLevel(yearLevel);

  StudentProfile copyWith({
    String? firstName,
    String? middleName,
    String? lastName,
    String? suffix,
    String? email,
    String? contactNumber,
    String? university,
    String? program,
    int? yearLevel,
    List<String>? skills,
    String? preferredCity,
    String? defaultResumeId,
    Resume? defaultResume,
    bool clearDefaultResume = false,
  }) {
    return StudentProfile(
      userId: userId,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      suffix: suffix ?? this.suffix,
      email: email ?? this.email,
      contactNumber: contactNumber ?? this.contactNumber,
      university: university ?? this.university,
      program: program ?? this.program,
      yearLevel: yearLevel ?? this.yearLevel,
      skills: skills ?? this.skills,
      preferredCity: preferredCity ?? this.preferredCity,
      defaultResumeId:
          clearDefaultResume ? null : (defaultResumeId ?? this.defaultResumeId),
      defaultResume:
          clearDefaultResume ? null : (defaultResume ?? this.defaultResume),
    );
  }
}
