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
        Center(child: AvatarCircle(name: s.fullName, radius: 40)),
        const SizedBox(height: 12),
        Text(
          s.fullName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        Text(
          s.email,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade700),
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
                label: 'Course',
                value: s.course,
              ),
              InfoRow(
                icon: Icons.stairs_outlined,
                label: 'Year level',
                value: s.yearLevel,
              ),
              InfoRow(
                icon: Icons.phone_outlined,
                label: 'Contact number',
                value: s.contact,
              ),
              InfoRow(
                icon: Icons.place_outlined,
                label: 'Preferred internship location',
                value: s.preferredLocation,
              ),
            ],
          ),
        ),
        const SectionTitle('Skills'),
        if (s.skills.isEmpty)
          Text('No skills added yet.', style: TextStyle(color: Colors.grey.shade600))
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
                      s.resume?.name ?? 'No resume uploaded',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (s.resume != null)
                      Text(
                        formatBytes(s.resume!.sizeBytes),
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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
