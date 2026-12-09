import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/application.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/status_widgets.dart';
import '../shared/chat_screen.dart';

class TrackingTab extends StatefulWidget {
  const TrackingTab({super.key});

  @override
  State<TrackingTab> createState() => _TrackingTabState();
}

class _TrackingTabState extends State<TrackingTab> {
  ApplicationStatus? _filter;

  Future<void> _refresh() async {
    final id = context.read<AuthProvider>().user?.id;
    if (id != null) await context.read<ApplicationProvider>().loadForStudent(id);
  }

  void _showDetails(Application a) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                a.internshipTitle,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                a.companyName,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  StatusChip(a.status),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      a.status.description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InfoRow(
                icon: Icons.description_outlined,
                label: 'Resume submitted',
                value: a.resumeName,
              ),
              InfoRow(
                icon: Icons.event_outlined,
                label: 'Date applied',
                value: formatDate(a.appliedAt),
              ),
              const SectionTitle('Status history'),
              StatusTimeline(history: a.history),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  openChatWith(
                    context,
                    companyId: a.companyId,
                    studentId: a.studentId,
                    internshipId: a.internshipId,
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Message Company'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApplicationProvider>();
    final all = provider.studentApps;
    final apps = _filter == null
        ? all
        : all.where((a) => a.status == _filter).toList();

    if (provider.loading && all.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: SkeletonList(count: 3),
      );
    }
    if (provider.error != null && all.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load applications',
        message: provider.error!,
        action: OutlinedButton(
          onPressed: _refresh,
          child: const Text('Retry'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('All (${all.length})'),
                    selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                ),
                for (final s in ApplicationStatus.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${s.label} (${provider.studentCount(s)})'),
                      selected: _filter == s,
                      onSelected: (_) => setState(() => _filter = s),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (apps.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: EmptyState(
                icon: Icons.assignment_outlined,
                title: all.isEmpty ? 'No applications yet' : 'Nothing here',
                message: all.isEmpty
                    ? 'Apply to an internship and track its progress here.'
                    : 'No applications have this status.',
              ),
            )
          else
            for (final a in apps)
              AppCard(
                onTap: () => _showDetails(a),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            a.internshipTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(a.status),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      a.companyName,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          size: 15,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Applied ${formatDate(a.appliedAt)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Updated ${formatDate(a.lastUpdate)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
