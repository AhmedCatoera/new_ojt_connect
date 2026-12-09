import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/resume_picker.dart';
import '../core/theme.dart';
import '../models/resume.dart';

/// Shows the chosen resume and a button to choose, replace, or clear it.
class ResumePickerCard extends StatelessWidget {
  final Resume? resume;
  final String? errorText;
  final String studentId;
  final ValueChanged<Resume> onPicked;
  final ValueChanged<String> onError;
  final VoidCallback? onCleared;

  const ResumePickerCard({
    super.key,
    required this.resume,
    required this.onPicked,
    required this.onError,
    this.studentId = '',
    this.errorText,
    this.onCleared,
  });

  Future<void> _pick() async {
    final result = await pickResume(studentId: studentId);
    if (result.cancelled) return;
    if (result.error != null) {
      onError(result.error!);
    } else {
      onPicked(result.file!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError ? cs.error : AppTheme.cardBorder(context),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cs.primary.withAlpha(24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  resume == null ? Icons.upload_file : Icons.description_outlined,
                  size: 24,
                  color: cs.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resume?.fileName ?? 'No resume selected',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      resume == null
                          ? 'PDF, DOC or DOCX, up to 5 MB'
                          : formatBytes(resume!.sizeBytes),
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (resume != null && onCleared != null)
                IconButton(
                  tooltip: 'Remove resume',
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: onCleared,
                ),
              TextButton(
                onPressed: _pick,
                child: Text(resume == null ? 'Choose' : 'Replace'),
              ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              errorText!,
              style: TextStyle(color: cs.error, fontSize: 12),
            ),
          ),
      ],
    );
  }
}
