import 'package:file_picker/file_picker.dart';

import '../models/resume.dart';
import 'constants.dart';

class ResumePickResult {
  final Resume? file;
  final String? error;

  const ResumePickResult({this.file, this.error});

  /// True when the user closed the picker without choosing anything.
  bool get cancelled => file == null && error == null;
}

/// Lets the user choose a resume and checks the type, size, and readable bytes
/// (TC-16). The raw file content stays in memory until uploaded to Cloudinary
/// and saved as a normalized `resumes/{id}` record.
Future<ResumePickResult> pickResume({String studentId = ''}) async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: AppConstants.allowedResumeExtensions,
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
    if (f.bytes == null || f.bytes!.isEmpty) {
      return const ResumePickResult(
        error: 'Could not read the selected file. Please choose another file.',
      );
    }
    return ResumePickResult(
      file: Resume(
        id: '',
        studentId: studentId,
        fileName: f.name,
        sizeBytes: f.size,
        bytes: f.bytes,
      ),
    );
  } catch (_) {
    return const ResumePickResult(
      error: 'Could not open the file picker. Please try again.',
    );
  }
}
