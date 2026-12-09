import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../models/application.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/status_widgets.dart';
import 'applicant_detail_screen.dart';
import 'subscription_screen.dart';

/// Applicant list used by the Applicants tab (all listings) and by the
/// per-listing screen. Basic search and status filter are free; filtering by
/// program and year level is a Premium feature.
class ApplicantsView extends StatefulWidget {
  final String? listingId;

  const ApplicantsView({super.key, this.listingId});

  @override
  State<ApplicantsView> createState() => _ApplicantsViewState();
}

class _ApplicantsViewState extends State<ApplicantsView> {
  final _search = TextEditingController();
  String _query = '';
  ApplicationStatus? _status;
  String? _program;
  int? _year;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final id = context.read<AuthProvider>().user?.id;
    if (id != null) await context.read<ApplicationProvider>().loadForCompany(id);
  }

  void _openAdvancedFilters() {
    String? program = _program;
    int? year = _year;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Advanced filters',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              AppDropdown(
                label: 'Academic program',
                icon: Icons.menu_book_outlined,
                value: program ?? 'All',
                items: ['All', ...AppConstants.programs],
                onChanged: (v) =>
                    setSheet(() => program = v == 'All' ? null : v),
              ),
              AppDropdown(
                label: 'Year level',
                icon: Icons.stairs_outlined,
                value: year == null ? 'All' : formatYearLevel(year!),
                items: [
                  'All',
                  for (final y in AppConstants.yearLevels) formatYearLevel(y),
                ],
                onChanged: (v) => setSheet(() {
                  if (v == null || v == 'All') {
                    year = null;
                  } else {
                    year = AppConstants.yearLevels.firstWhere(
                      (y) => formatYearLevel(y) == v,
                      orElse: () => 1,
                    );
                  }
                }),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setSheet(() {
                        program = null;
                        year = null;
                      }),
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _program = program;
                          _year = year;
                        });
                        Navigator.of(sheetContext).pop();
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ],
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
    final isPremium = context.watch<AuthProvider>().company?.isPremium ?? false;

    var source = provider.companyApps;
    if (widget.listingId != null) {
      source = source.where((a) => a.internshipId == widget.listingId).toList();
    }
    final q = _query.trim().toLowerCase();
    final apps = source.where((a) {
      if (q.isNotEmpty &&
          !'${a.studentName} ${a.studentUniversity} ${a.studentProgram}'
              .toLowerCase()
              .contains(q)) {
        return false;
      }
      if (_status != null && a.status != _status) return false;
      if (_program != null && a.studentProgram != _program) return false;
      if (_year != null && a.studentYearLevel != _year) return false;
      return true;
    }).toList();

    if (provider.loading && source.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: SkeletonList(count: 4),
      );
    }
    if (provider.error != null && source.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load applicants',
        message: provider.error!,
        action: OutlinedButton(
          onPressed: _refresh,
          child: const Text('Retry'),
        ),
      );
    }

    final advancedActive = _program != null || _year != null;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: fieldDecoration(
                    'Search applicants',
                    icon: Icons.search,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Badge(
                isLabelVisible: advancedActive,
                smallSize: 10,
                child: IconButton.filledTonal(
                  tooltip: isPremium
                      ? 'Advanced filters'
                      : 'Advanced filters (Premium)',
                  onPressed: isPremium
                      ? _openAdvancedFilters
                      : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SubscriptionScreen(),
                            ),
                          ),
                  icon: Icon(isPremium ? Icons.tune : Icons.lock_outline),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _status == null,
                    onSelected: (_) => setState(() => _status = null),
                  ),
                ),
                for (final s in ApplicationStatus.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.label),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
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
                icon: Icons.people_outline,
                title: source.isEmpty ? 'No applicants yet' : 'No matches',
                message: source.isEmpty
                    ? 'Students who apply will appear here.'
                    : 'Try changing your search or filters.',
              ),
            )
          else
            for (final a in apps)
              AppCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ApplicantDetailScreen(applicationId: a.id),
                  ),
                ),
                child: Row(
                  children: [
                    AvatarCircle(
                      name: a.studentName,
                      initials: a.studentInitials,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.studentName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${a.studentProgram}, ${a.studentYearLevelLabel}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (widget.listingId == null)
                            Text(
                              a.internshipTitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          Text(
                            'Applied ${formatDate(a.appliedAt)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusChip(a.status),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
