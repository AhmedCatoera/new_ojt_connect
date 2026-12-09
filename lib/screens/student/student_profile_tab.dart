import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import 'edit_student_profile_screen.dart';

class StudentProfileTab extends StatelessWidget {
  const StudentProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AuthProvider>().student;
    if (s == null) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: AvatarCircle(
            name: s.fullName,
            initials: s.initials,
            radius: 40,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          s.fullName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        Text(
          s.email,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EditStudentProfileScreen()),
          ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit Profile'),
        ),
        const SectionTitle('Academic information'),
        AppCard(
          child: Column(
            children: [
              InfoRow(
                icon: Icons.school_outlined,
                label: 'University or college',
                value: s.university,
              ),
              InfoRow(
                icon: Icons.menu_book_outlined,
                label: 'Program',
                value: s.program,
              ),
              InfoRow(
                icon: Icons.stairs_outlined,
                label: 'Year level',
                value: s.yearLevelLabel,
              ),
              InfoRow(
                icon: Icons.phone_outlined,
                label: 'Contact number',
                value: s.contactNumber,
              ),
              InfoRow(
                icon: Icons.place_outlined,
                label: 'Preferred city',
                value: s.preferredCity,
              ),
            ],
          ),
        ),
        const SectionTitle('Skills'),
        if (s.skills.isEmpty)
          Text(
            'No skills added yet.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final skill in s.skills) TagChip(skill)],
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.defaultResume?.fileName ?? 'No resume uploaded',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (s.defaultResume != null)
                      Text(
                        formatBytes(s.defaultResume!.sizeBytes),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
