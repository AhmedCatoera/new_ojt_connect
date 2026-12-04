import 'package:file_picker/file_picker.dart';

import '../models/student_profile.dart';
import 'constants.dart';

class ResumePickResult {
  final ResumeFile? file;
  final String? error;

  const ResumePickResult({this.file, this.error});

  /// True when the user closed the picker without choosing anything.
  bool get cancelled => file == null && error == null;
}

/// Lets the user choose a resume and checks the type and size (TC-16).
///
/// The file content is kept in memory until it is uploaded to storage.
Future<ResumePickResult> pickResume() async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return const ResumePickResult();
    }
    final f = result.files.first;
    final ext = (f.extension ?? '').toLowerCase();
    if (!AppConstants.allowedResumeExtensions.contains(ext)) {
      return const ResumePickResult(
        error: 'Unsupported file type. Please upload a PDF, DOC, or DOCX file.',
      );
    }
    if (f.size > AppConstants.maxResumeBytes) {
      return const ResumePickResult(
        error: 'File is too large. The maximum size is 5 MB.',
      );
    }
    return ResumePickResult(
      file: ResumeFile(name: f.name, sizeBytes: f.size, bytes: f.bytes),
    );
  } catch (_) {
    return const ResumePickResult(
      error: 'Could not open the file picker. Please try again.',
    );
  }
}
