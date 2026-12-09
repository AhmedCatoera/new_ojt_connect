import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/matching.dart';
import '../core/theme.dart';
import '../models/internship.dart';
import 'common.dart';

class InternshipCard extends StatelessWidget {
  final Internship internship;
  final InternshipMatch? match;
  final VoidCallback onTap;

  const InternshipCard({
    super.key,
    required this.internship,
    this.match,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final i = internship;
    final m = match;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyAvatar(
                name: i.companyName,
                size: 46,
                heroTag: 'company_avatar_${i.id}',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      i.companyName,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (m != null && m.score > 0) ...[
                const SizedBox(width: 8),
                _MatchBadge(match: m),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TagChip(i.city, icon: Icons.place_outlined),
              TagChip(i.arrangement.label, icon: Icons.apartment_outlined),
              TagChip('${i.hours} hrs', icon: Icons.schedule),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.event_outlined, size: 15, color: cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                'Apply by ${formatDate(i.deadline)}',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              const Spacer(),
              Text(
                '${i.slots} slot${i.slots == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MatchBadge extends StatelessWidget {
  final InternshipMatch match;

  const _MatchBadge({required this.match});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bool filled = match.isGoodMatch;
    final Color bg;
    final Color fg;
    if (match.isStrongMatch) {
      bg = AppTheme.emerald;
      fg = Colors.white;
    } else if (filled) {
      bg = cs.primary;
      fg = cs.onPrimary;
    } else {
      bg = cs.surfaceContainerHighest;
      fg = cs.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            '${match.score}% Match',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
