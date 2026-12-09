import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/matching.dart';
import '../../core/theme.dart';
import '../../models/application.dart';
import '../../models/internship.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/internship_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/internship_card.dart';
import '../shared/settings_screen.dart';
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
    String? city = p.city;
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
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    AppDropdown(
                      label: 'City',
                      icon: Icons.place_outlined,
                      value: city ?? 'All',
                      items: ['All', ...AppConstants.cities],
                      onChanged: (v) =>
                          setSheet(() => city = v == 'All' ? null : v),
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
                              city = null;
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
                                city: city,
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
    final cs = Theme.of(context).colorScheme;
    final internships = context.watch<InternshipProvider>();
    final apps = context.watch<ApplicationProvider>();
    final student = context.watch<AuthProvider>().student;
    final firstName = student?.shortName ?? '';
    final results = internships.filteredFor(student);
    final filterCount = internships.activeFilterCount;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Branded curved hero header with glassmorphic stat tiles.
          Container(
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient(context),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                firstName.isEmpty ? 'Hello!' : 'Hello, $firstName',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Find an internship that fits your program.',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(215),
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Settings',
                          color: Colors.white,
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _HeroStat(
                          label: 'Applied',
                          value: apps.studentApps.length,
                          icon: Icons.send_outlined,
                        ),
                        const SizedBox(width: 10),
                        _HeroStat(
                          label: 'Interviews',
                          value: apps.studentCount(ApplicationStatus.interview),
                          icon: Icons.event_available_outlined,
                        ),
                        const SizedBox(width: 10),
                        _HeroStat(
                          label: 'Accepted',
                          value: apps.studentCount(ApplicationStatus.accepted),
                          icon: Icons.star_outline,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: internships.setQuery,
                        textInputAction: TextInputAction.search,
                        decoration: fieldDecoration(
                          'Search title, company, skill...',
                          icon: Icons.search,
                        ).copyWith(
                          suffixIcon: internships.query.isEmpty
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
                      child: SizedBox(
                        width: 50,
                        height: 50,
                        child: IconButton.filled(
                          tooltip: 'Filters',
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _openFilters,
                          icon: const Icon(Icons.tune),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: const Text('All types'),
                          selected: internships.arrangement == null,
                          onSelected: (_) => internships.setArrangement(null),
                        ),
                      ),
                      for (final a in Arrangement.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            showCheckmark: false,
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
                  const SkeletonList(count: 3)
                else if (internships.error != null && results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: EmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: 'Could not load internships',
                      message: internships.error!,
                      action: OutlinedButton(
                        onPressed: _refresh,
                        child: const Text('Retry'),
                      ),
                    ),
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
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text(
                        '${results.length} internship${results.length == 1 ? '' : 's'} available',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      _SortPillToggle(
                        selected: internships.sort,
                        onChanged: internships.setSort,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final i in results)
                    InternshipCard(
                      internship: i,
                      match: student == null ? null : matchInternship(i, student),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => InternshipDetailsScreen(internship: i),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(28),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withAlpha(46)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: Colors.white.withAlpha(235)),
                const SizedBox(width: 6),
                Text(
                  '$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: Colors.white.withAlpha(215),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortPillToggle extends StatelessWidget {
  final InternshipSort selected;
  final ValueChanged<InternshipSort> onChanged;

  const _SortPillToggle({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SortOption(
            label: 'Recommended',
            icon: Icons.auto_awesome,
            active: selected == InternshipSort.recommended,
            onTap: () => onChanged(InternshipSort.recommended),
          ),
          _SortOption(
            label: 'Newest',
            active: selected == InternshipSort.newest,
            onTap: () => onChanged(InternshipSort.newest),
          ),
        ],
      ),
    );
  }
}

class _SortOption extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool active;
  final VoidCallback onTap;

  const _SortOption({
    required this.label,
    this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? cs.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: active ? cs.primary : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? cs.onSurface : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
