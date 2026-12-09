import 'dart:typed_data';

/// Normalized resume record stored in `resumes/{id}`.
///
/// Both `students/{uid}.defaultResumeId` and `applications/{id}.resumeId`
/// reference this document by [id] instead of duplicating file metadata.
class Resume {
  final String id;
  final String studentId;
  final String fileName;
  final int sizeBytes;

  /// Download link once the file is hosted (Cloudinary).
  final String? url;

  final DateTime? uploadedAt;

  /// Raw file content. Only set right after the user picks a file; it is
  /// uploaded and then dropped (never stored in Firestore).
  final Uint8List? bytes;

  const Resume({
    required this.id,
    required this.studentId,
    required this.fileName,
    required this.sizeBytes,
    this.url,
    this.uploadedAt,
    this.bytes,
  });

  bool get isUploaded => id.isNotEmpty && bytes == null;
}
