import 'dart:typed_data';

class ResumeFile {
  final String name;
  final int sizeBytes;

  /// Download link once the file is hosted (Cloudinary).
  final String? url;

  /// Raw file content. Only set right after the user picks a file; it is
  /// uploaded and then dropped.
  final Uint8List? bytes;

  const ResumeFile({
    required this.name,
    required this.sizeBytes,
    this.url,
    this.bytes,
  });
}

class StudentProfile {
  final String userId;
  final String fullName;
  final String email;
  final String contact;
  final String university;
  final String course;
  final String yearLevel;
  final List<String> skills;
  final String preferredLocation;
  final ResumeFile? resume;

  const StudentProfile({
    required this.userId,
    required this.fullName,
    required this.email,
    this.contact = '',
    required this.university,
    required this.course,
    required this.yearLevel,
    this.skills = const [],
    this.preferredLocation = '',
    this.resume,
  });

  StudentProfile copyWith({
    String? fullName,
    String? contact,
    String? university,
    String? course,
    String? yearLevel,
    List<String>? skills,
    String? preferredLocation,
    ResumeFile? resume,
  }) {
    return StudentProfile(
      userId: userId,
      fullName: fullName ?? this.fullName,
      email: email,
      contact: contact ?? this.contact,
      university: university ?? this.university,
      course: course ?? this.course,
      yearLevel: yearLevel ?? this.yearLevel,
      skills: skills ?? this.skills,
      preferredLocation: preferredLocation ?? this.preferredLocation,
      resume: resume ?? this.resume,
    );
  }
}
