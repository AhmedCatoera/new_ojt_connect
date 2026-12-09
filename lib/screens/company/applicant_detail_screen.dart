import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../data/app_repository.dart';
import '../../models/application.dart';
import '../../models/student_profile.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/status_widgets.dart';
import '../shared/access_denied.dart';
import '../shared/chat_screen.dart';

class ApplicantDetailScreen extends StatefulWidget {
  final String applicationId;

  const ApplicantDetailScreen({super.key, required this.applicationId});

  @override
  State<ApplicantDetailScreen> createState() => _ApplicantDetailScreenState();
}

class _ApplicantDetailScreenState extends State<ApplicantDetailScreen> {
  Future<StudentProfile>? _profileFuture;
  ApplicationStatus? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<ApplicationProvider>().companyAppById(widget.applicationId);
    if (app != null) {
      _profileFuture = context.read<AppRepository>().getStudentProfile(app.studentId);
    }
  }

  Future<void> _updateStatus(Application app) async {
    final next = _selected;
    if (next == null || next == app.status) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Update status?'),
        content: Text(
          'Change ${app.studentName}\'s application from '
          '${app.status.label} to ${next.label}? The student will be notified.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    final error = await context
        .read<ApplicationProvider>()
        .updateStatus(app.id, next);
    if (!mounted) return;
    setState(() => _saving = false);
    showSnack(
      context,
      error ?? 'Status updated to ${next.label}',
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Role-based access control: employers only.
    if (!context.watch<AuthProvider>().isEmployer) {
      return const AccessDeniedScreen();
    }
    final app = context.watch<ApplicationProvider>().companyAppById(widget.applicationId);
    if (app == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Applicant')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Applicant not found',
          message: 'This application is no longer available.',
        ),
      );
    }
    _selected ??= app.status;

    return Scaffold(
      appBar: AppBar(title: const Text('Applicant')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              AvatarCircle(
                name: app.studentName,
                initials: app.studentInitials,
                radius: 30,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.studentName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Applied for ${app.internshipTitle}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              StatusChip(app.status),
              const SizedBox(width: 10),
              Text(
                'Applied ${formatDate(app.appliedAt)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => openChatWith(
              context,
              companyId: app.companyId,
              studentId: app.studentId,
              internshipId: app.internshipId,
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Message Applicant'),
          ),
          const SectionTitle('Student profile'),
          FutureBuilder<StudentProfile>(
            future: _profileFuture,
            initialData: app.student,
            builder: (context, snap) {
              if (snap.data == null &&
                  snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final s = snap.data;
              if (s == null) {
                return const Text('Student profile could not be loaded.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Column(
                      children: [
                        InfoRow(
                          icon: Icons.mail_outline,
                          label: 'Email',
                          value: s.email,
                        ),
                        InfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Contact number',
                          value: s.contactNumber,
                        ),
                        InfoRow(
                          icon: Icons.school_outlined,
                          label: 'University or college',
                          value: s.university,
                        ),
                        InfoRow(
                          icon: Icons.menu_book_outlined,
                          label: 'Program and year',
                          value: '${s.program}, ${s.yearLevelLabel}',
                        ),
                        InfoRow(
                          icon: Icons.place_outlined,
                          label: 'Preferred city',
                          value: s.preferredCity,
                        ),
                      ],
                    ),
                  ),
                  if (s.skills.isNotEmpty) ...[
                    const SectionTitle('Skills'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final k in s.skills) TagChip(k)],
                    ),
                  ],
                ],
              );
            },
          ),
          const SectionTitle('Resume'),
          AppCard(
            child: Row(
              children: [
                Icon(
                  Icons.description_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    app.resumeName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final url = app.resumeUrl;
                    if (url == null) {
                      showSnack(context, 'No resume file is available for this application.');
                      return;
                    }
                    final ok = await launchUrl(
                      Uri.parse(url),
                      mode: LaunchMode.externalApplication,
                    );
                    if (!ok && context.mounted) {
                      showSnack(context, 'Could not open the resume.', error: true);
                    }
                  },
                  child: const Text('View'),
                ),
              ],
            ),
          ),
          const SectionTitle('Update status'),
          AppDropdown(
            label: 'Application status',
            icon: Icons.flag_outlined,
            value: _selected?.label,
            items: [for (final s in ApplicationStatus.values) s.label],
            onChanged: (label) => setState(() {
              _selected = ApplicationStatus.values
                  .firstWhere((s) => s.label == label, orElse: () => app.status);
            }),
          ),
          LoadingButton(
            label: 'Update Status',
            loading: _saving,
            onPressed: _selected == app.status ? null : () => _updateStatus(app),
          ),
          const SectionTitle('Status history'),
          StatusTimeline(history: app.history),
        ],
      ),
    );
  }
}
