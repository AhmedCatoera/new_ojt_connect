import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/resume_picker.dart';
import '../models/student_profile.dart';
import 'common.dart';

/// Shows the chosen resume and a button to choose or replace it.
class ResumePickerCard extends StatelessWidget {
  final ResumeFile? resume;
  final String? errorText;
  final ValueChanged<ResumeFile> onPicked;
  final ValueChanged<String> onError;

  const ResumePickerCard({
    super.key,
    required this.resume,
    required this.onPicked,
    required this.onError,
    this.errorText,
  });

  Future<void> _pick() async {
    final result = await pickResume();
    if (result.cancelled) return;
    if (result.error != null) {
      onError(result.error!);
    } else {
      onPicked(result.file!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError ? Colors.red.shade400 : const Color(0xFFD5DAE5),
            ),
          ),
          child: Row(
            children: [
              Icon(
                resume == null ? Icons.upload_file : Icons.description_outlined,
                size: 30,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resume?.name ?? 'No resume selected',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      resume == null
                          ? 'PDF, DOC or DOCX, up to 5 MB'
                          : formatBytes(resume!.sizeBytes),
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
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
              style: TextStyle(color: Colors.red.shade700, fontSize: 12),
            ),
          ),
      ],
    );
  }
}
