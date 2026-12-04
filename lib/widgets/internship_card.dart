import 'package:flutter/material.dart';

import '../core/format.dart';
import '../models/internship.dart';
import 'common.dart';

class InternshipCard extends StatelessWidget {
  final Internship internship;
  final VoidCallback onTap;

  const InternshipCard({super.key, required this.internship, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final i = internship;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarCircle(name: i.companyName, radius: 22),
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TagChip(i.location, icon: Icons.place_outlined),
              TagChip(i.arrangement.label, icon: Icons.apartment_outlined),
              TagChip('${i.hours} hrs', icon: Icons.schedule),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.event_outlined, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(
                'Apply by ${formatDate(i.deadline)}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              const Spacer(),
              Text(
                '${i.slots} slot${i.slots == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
