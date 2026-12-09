import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/matching.dart';
import '../../core/theme.dart';
import '../../models/internship.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../shared/chat_screen.dart';
import 'apply_screen.dart';

class InternshipDetailsScreen extends StatelessWidget {
  final Internship internship;

  const InternshipDetailsScreen({super.key, required this.internship});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final i = internship;
    final applied = context.watch<ApplicationProvider>().hasApplied(i.id);
    final student = context.watch<AuthProvider>().student;
    final match = student == null ? null : matchInternship(i, student);

    return Scaffold(
      appBar: AppBar(title: const Text('Internship details')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyAvatar(
                name: i.companyName,
                size: 62,
                subtle: true,
                heroTag: 'company_avatar_${i.id}',
              ),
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
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      i.companyName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        TagChip(i.city, icon: Icons.place_outlined),
                        TagChip(i.arrangement.label),
                        TagChip(i.industry),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (match != null) ...[
            const SizedBox(height: 18),
            _MatchSummaryCard(
              match: match,
              city: i.city,
              studentProgram: student!.program,
            ),
          ],
          const SizedBox(height: 14),
          // 2x2 compact key specs grid
          Row(
            children: [
              _SpecTile(
                icon: Icons.schedule,
                value: '${i.hours} Hours',
                label: 'Training hours',
              ),
              const SizedBox(width: 10),
              _SpecTile(
                icon: Icons.people_outline,
                value: '${i.slots} Slot${i.slots == 1 ? '' : 's'}',
                label: 'Available',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _SpecTile(
                icon: Icons.event_outlined,
                value: formatDate(i.deadline),
                label: 'Deadline',
              ),
              const SizedBox(width: 10),
              _SpecTile(
                icon: Icons.work_outline,
                value: i.arrangement.label,
                label: 'Work setup',
              ),
            ],
          ),
          if (i.address.isNotEmpty) ...[
            const SizedBox(height: 10),
            AppCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: InfoRow(
                icon: Icons.location_on_outlined,
                label: 'Full address',
                value: i.fullLocation,
              ),
            ),
          ],
          if (i.skills.isNotEmpty) ...[
            const SizedBox(height: 6),
            const SectionTitle('Required skills'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in i.skills)
                  () {
                    final matched = match != null && match.matchedSkills.contains(s);
                    return TagChip(
                      s,
                      icon: matched ? Icons.check_circle : null,
                      color: matched ? AppTheme.emerald : cs.onSurfaceVariant,
                    );
                  }(),
              ],
            ),
          ],
          const SectionTitle('About the internship'),
          Text(
            i.description,
            style: TextStyle(height: 1.5, color: cs.onSurface),
          ),
          const SectionTitle('Qualifications'),
          Text(
            i.qualifications,
            style: TextStyle(height: 1.5, color: cs.onSurface),
          ),
          if (i.preferredPrograms.isNotEmpty) ...[
            const SectionTitle('Preferred programs'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final p in i.preferredPrograms) TagChip(p)],
            ),
          ],
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: AppTheme.cardBorder(context))),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                if (student != null) ...[
                  SizedBox(
                    width: 52,
                    height: 50,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(52, 50),
                      ),
                      onPressed: () => openChatWith(
                        context,
                        companyId: i.companyId,
                        studentId: student.userId,
                        internshipId: i.id,
                      ),
                      child: const Icon(Icons.chat_bubble_outline),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: applied
                      ? OutlinedButton.icon(
                          // Tapping shows the duplicate-application message (TC-17).
                          onPressed: () =>
                              showSnack(context, 'You have already applied'),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Applied'),
                        )
                      : FilledButton(
                          onPressed: i.isOpen
                              ? () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ApplyScreen(internship: i),
                                    ),
                                  )
                              : null,
                          child: Text(
                            i.isOpen ? 'Apply Now' : 'Applications closed',
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _SpecTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.primary.withAlpha(24),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: cs.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchSummaryCard extends StatelessWidget {
  final InternshipMatch match;
  final String city;
  final String studentProgram;

  const _MatchSummaryCard({
    required this.match,
    required this.city,
    required this.studentProgram,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = match.isStrongMatch ? AppTheme.emerald : cs.primary;
    final programText = match.programMatched
        ? 'Matches $studentProgram'
        : match.openToAllPrograms
            ? 'Open to all academic programs'
            : 'Prefers other academic programs';
    final cityText = match.isRemote
        ? 'Remote-friendly arrangement'
        : match.cityMatched
            ? 'Matches $city'
            : 'Located in $city';
    final skillText = match.totalRequiredSkills == 0
        ? 'No specific skills required'
        : '${match.matchedSkills.length} of ${match.totalRequiredSkills} required skills matched';

    return AppCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profile Match',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              TagChip(
                match.isStrongMatch
                    ? 'Strong match'
                    : match.isGoodMatch
                        ? 'Good match'
                        : 'Partial match',
                icon: Icons.auto_awesome,
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 66,
                height: 66,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 66,
                      height: 66,
                      child: CircularProgressIndicator(
                        value: match.score / 100,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: cs.surfaceContainerHighest,
                        color: color,
                      ),
                    ),
                    Text(
                      '${match.score}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _MatchReason(
                      matched: match.programMatched || match.openToAllPrograms,
                      text: programText,
                    ),
                    _MatchReason(
                      matched: match.totalRequiredSkills == 0 ||
                          match.matchedSkills.isNotEmpty,
                      text: skillText,
                    ),
                    _MatchReason(matched: match.cityMatched, text: cityText),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MatchReason extends StatelessWidget {
  final bool matched;
  final String text;

  const _MatchReason({required this.matched, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              matched ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 16,
              color: matched ? AppTheme.emerald : cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12.5, color: cs.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
