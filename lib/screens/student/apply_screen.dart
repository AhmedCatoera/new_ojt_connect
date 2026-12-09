import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_repository.dart';
import '../../models/internship.dart';
import '../../models/resume.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/resume_picker_card.dart';

class ApplyScreen extends StatefulWidget {
  final Internship internship;

  const ApplyScreen({super.key, required this.internship});

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  Resume? _resume;
  String? _resumeError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // Pre-select the resume already saved on the profile, if any.
    _resume = context.read<AuthProvider>().student?.defaultResume;
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    final apps = context.read<ApplicationProvider>();
    final student = auth.student;
    if (student == null) return;

    if (_resume == null) {
      setState(
        () => _resumeError = 'Please upload your resume before submitting',
      );
      return;
    }
    setState(() {
      _resumeError = null;
      _submitting = true;
    });

    // Store a newly picked resume first (Cloudinary + normalized `resumes/{id}`).
    Resume resume;
    try {
      resume = await auth.ensureResumeUploaded(_resume!);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showSnack(context, e.message, error: true);
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showSnack(
        context,
        'Could not upload your resume. Please try again.',
        error: true,
      );
      return;
    }
    if (!mounted) return;
    _resume = resume;

    final error = await apps.submit(
      internship: widget.internship,
      student: student,
      resume: resume,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() => _submitting = false);
      showSnack(context, error, error: true);
      return;
    }

    // Keep the resume as default on the profile so the next application is one tap.
    if (student.defaultResumeId == null) {
      await auth.saveStudentProfile(
        student.copyWith(
          defaultResumeId: resume.id,
          defaultResume: resume,
        ),
      );
      if (!mounted) return;
    }
    setState(() => _submitting = false);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Color(0xFF1B8A4B), size: 48),
        title: const Text('Application submitted'),
        content: Text(
          'Your application for ${widget.internship.title} at '
          '${widget.internship.companyName} was saved with the status Pending. '
          'You can follow it under My Applications.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.internship;
    final student = context.watch<AuthProvider>().student;

    return Scaffold(
      appBar: AppBar(title: const Text('Apply')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Row(
              children: [
                CompanyAvatar(name: i.companyName, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        i.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        i.companyName,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Requirements'),
          Text(i.qualifications, style: const TextStyle(height: 1.45)),
          const SectionTitle('Your details'),
          if (student != null)
            AppCard(
              child: Column(
                children: [
                  InfoRow(
                    icon: Icons.person_outline,
                    label: 'Name',
                    value: student.fullName,
                  ),
                  InfoRow(
                    icon: Icons.school_outlined,
                    label: 'School',
                    value: student.university,
                  ),
                  InfoRow(
                    icon: Icons.menu_book_outlined,
                    label: 'Program and year',
                    value: '${student.program}, ${student.yearLevelLabel}',
                  ),
                ],
              ),
            ),
          const SectionTitle('Resume'),
          ResumePickerCard(
            resume: _resume,
            studentId: student?.userId ?? '',
            errorText: _resumeError,
            onPicked: (f) => setState(() {
              _resume = f;
              _resumeError = null;
            }),
            onError: (msg) => setState(() => _resumeError = msg),
          ),
          const SizedBox(height: 24),
          LoadingButton(
            label: 'Submit Application',
            icon: Icons.send,
            loading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
