import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/application.dart';
import '../../models/internship.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/internship_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/internship_card.dart';
import 'internship_details_screen.dart';

class BrowseTab extends StatefulWidget {
  const BrowseTab({super.key});

  @override
  State<BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<BrowseTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() => context.read<InternshipProvider>().loadOpen();

  void _openFilters() {
    final p = context.read<InternshipProvider>();
    String? location = p.location;
    String? program = p.program;
    String? industry = p.industry;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Filter internships',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    AppDropdown(
                      label: 'Location',
                      icon: Icons.place_outlined,
                      value: location ?? 'All',
                      items: ['All', ...AppConstants.locations],
                      onChanged: (v) =>
                          setSheet(() => location = v == 'All' ? null : v),
                    ),
                    AppDropdown(
                      label: 'Academic program',
                      icon: Icons.menu_book_outlined,
                      value: program ?? 'All',
                      items: ['All', ...AppConstants.programs],
                      onChanged: (v) =>
                          setSheet(() => program = v == 'All' ? null : v),
                    ),
                    AppDropdown(
                      label: 'Industry',
                      icon: Icons.category_outlined,
                      value: industry ?? 'All',
                      items: ['All', ...AppConstants.industries],
                      onChanged: (v) =>
                          setSheet(() => industry = v == 'All' ? null : v),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setSheet(() {
                              location = null;
                              program = null;
                              industry = null;
                            }),
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              p.setFilters(
                                location: location,
                                program: program,
                                industry: industry,
                              );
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
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final internships = context.watch<InternshipProvider>();
    final apps = context.watch<ApplicationProvider>();
    final name = context.watch<AuthProvider>().student?.fullName ?? '';
    final firstName = name.split(' ').first;
    final results = internships.filtered;
    final filterCount = internships.activeFilterCount;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            firstName.isEmpty ? 'Hello!' : 'Hello, $firstName',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Find an internship that fits your program.',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatBox(
                label: 'Applied',
                value: apps.studentApps.length,
                icon: Icons.send_outlined,
              ),
              const SizedBox(width: 10),
              _StatBox(
                label: 'Interviews',
                value: apps.studentCount(ApplicationStatus.interview),
                icon: Icons.record_voice_over_outlined,
              ),
              const SizedBox(width: 10),
              _StatBox(
                label: 'Accepted',
                value: apps.studentCount(ApplicationStatus.accepted),
                icon: Icons.check_circle_outline,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: internships.setQuery,
                  textInputAction: TextInputAction.search,
                  decoration: fieldDecoration(
                    'Search title, company, skill',
                    icon: Icons.search,
                  ).copyWith(
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              internships.setQuery('');
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Badge(
                label: Text('$filterCount'),
                isLabelVisible: filterCount > 0,
                child: IconButton.filledTonal(
                  tooltip: 'Filters',
                  onPressed: _openFilters,
                  icon: const Icon(Icons.tune),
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
                    label: const Text('All types'),
                    selected: internships.arrangement == null,
                    onSelected: (_) => internships.setArrangement(null),
                  ),
                ),
                for (final a in Arrangement.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(a.label),
                      selected: internships.arrangement == a,
                      onSelected: (_) => internships.setArrangement(a),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (internships.loading && results.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: EmptyState(
                icon: Icons.search_off,
                title: 'No internships found',
                message: 'Try a different keyword or clear your filters.',
                action: OutlinedButton(
                  onPressed: () {
                    _search.clear();
                    internships.clearFilters();
                  },
                  child: const Text('Clear filters'),
                ),
              ),
            )
          else ...[
            Text(
              '${results.length} internship${results.length == 1 ? '' : 's'} available',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            for (final i in results)
              InternshipCard(
                internship: i,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InternshipDetailsScreen(internship: i),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _StatBox({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 6),
            Text(
              '$value',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          ],
        ),
      ),
    );
  }
}
