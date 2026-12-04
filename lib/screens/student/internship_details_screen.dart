import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/internship.dart';
import '../../providers/application_provider.dart';
import '../../widgets/common.dart';
import 'apply_screen.dart';

class InternshipDetailsScreen extends StatelessWidget {
  final Internship internship;

  const InternshipDetailsScreen({super.key, required this.internship});

  @override
  Widget build(BuildContext context) {
    final i = internship;
    final applied = context.watch<ApplicationProvider>().hasApplied(i.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Internship details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              AvatarCircle(name: i.companyName, radius: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      i.companyName,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TagChip(i.location, icon: Icons.place_outlined),
              TagChip(i.arrangement.label, icon: Icons.apartment_outlined),
              TagChip(i.industry, icon: Icons.category_outlined),
            ],
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.schedule,
                  label: 'Required training hours',
                  value: '${i.hours} hours',
                ),
                InfoRow(
                  icon: Icons.people_outline,
                  label: 'Available slots',
                  value: '${i.slots}',
                ),
                InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Application deadline',
                  value: formatDate(i.deadline),
                ),
                InfoRow(
                  icon: Icons.apartment_outlined,
                  label: 'Arrangement',
                  value: i.arrangement.label,
                ),
              ],
            ),
          ),
          const SectionTitle('About the internship'),
          Text(i.description, style: const TextStyle(height: 1.45)),
          const SectionTitle('Qualifications'),
          Text(i.qualifications, style: const TextStyle(height: 1.45)),
          if (i.preferredPrograms.isNotEmpty) ...[
            const SectionTitle('Preferred programs'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final p in i.preferredPrograms) TagChip(p)],
            ),
          ],
          if (i.skills.isNotEmpty) ...[
            const SectionTitle('Required skills'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final s in i.skills) TagChip(s)],
            ),
          ],
          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: applied
              ? OutlinedButton.icon(
                  // Tapping shows the duplicate-application message (TC-17).
                  onPressed: () => showSnack(context, 'You have already applied'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Applied'),
                )
              : FilledButton(
                  onPressed: i.isOpen
                      ? () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ApplyScreen(internship: i),
                            ),
                          )
                      : null,
                  child: Text(i.isOpen ? 'Apply Now' : 'Applications closed'),
                ),
        ),
      ),
    );
  }
}
