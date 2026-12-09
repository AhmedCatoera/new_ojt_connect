import 'package:flutter/material.dart';

import '../core/format.dart';
import '../models/application.dart';

Color statusColor(ApplicationStatus s, {bool dark = false}) {
  switch (s) {
    case ApplicationStatus.pending:
      return dark ? const Color(0xFFF5B731) : const Color(0xFFB47B00);
    case ApplicationStatus.underReview:
      return dark ? const Color(0xFF6B9BFF) : const Color(0xFF1E5FBF);
    case ApplicationStatus.interview:
      return dark ? const Color(0xFFB78BFF) : const Color(0xFF7A3FC4);
    case ApplicationStatus.accepted:
      return dark ? const Color(0xFF4ADE80) : const Color(0xFF1B8A4B);
    case ApplicationStatus.rejected:
      return dark ? const Color(0xFFF87171) : const Color(0xFFC23B3B);
  }
}

IconData statusIcon(ApplicationStatus s) {
  switch (s) {
    case ApplicationStatus.pending:
      return Icons.hourglass_top;
    case ApplicationStatus.underReview:
      return Icons.visibility_outlined;
    case ApplicationStatus.interview:
      return Icons.record_voice_over_outlined;
    case ApplicationStatus.accepted:
      return Icons.check_circle_outline;
    case ApplicationStatus.rejected:
      return Icons.cancel_outlined;
  }
}

class StatusChip extends StatelessWidget {
  final ApplicationStatus status;

  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = statusColor(status, dark: isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(isDark ? 38 : 26),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon(status), size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical list of every status the application has been through.
class StatusTimeline extends StatelessWidget {
  final List<StatusChange> history;

  const StatusTimeline({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = history.reversed.toList();
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      Icon(
                        statusIcon(items[i].status),
                        size: 20,
                        color: statusColor(items[i].status, dark: isDark),
                      ),
                      if (i != items.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: cs.outlineVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].status.label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          formatDate(items[i].changedAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
