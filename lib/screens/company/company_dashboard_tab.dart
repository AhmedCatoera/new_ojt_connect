import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/app_user.dart';
import '../../models/application.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/internship_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/status_widgets.dart';
import '../shared/messages_screen.dart';
import '../shared/settings_screen.dart';
import 'applicant_detail_screen.dart';
import 'create_listing_screen.dart';
import 'subscription_screen.dart';

class CompanyDashboardTab extends StatelessWidget {
  final ValueChanged<int> onGoToTab;

  const CompanyDashboardTab({super.key, required this.onGoToTab});

  Future<void> _refresh(BuildContext context) async {
    final id = context.read<AuthProvider>().user?.id;
    if (id == null) return;
    await Future.wait([
      context.read<InternshipProvider>().loadCompanyListings(id),
      context.read<ApplicationProvider>().loadForCompany(id),
      context.read<ChatProvider>().load(id, UserRole.employer),
      context.read<NotificationProvider>().load(id),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final company = context.watch<AuthProvider>().company;
    final listings = context.watch<InternshipProvider>().companyListings;
    final apps = context.watch<ApplicationProvider>();
    final unreadChats =
        context.watch<ChatProvider>().totalUnreadFor(UserRole.employer);
    if (company == null) return const Center(child: CircularProgressIndicator());

    final active = listings.where((l) => l.isOpen).length;
    final recent = apps.companyApps.take(3).toList();

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Branded curved hero header with overlapping KPI metric cards.
          Stack(
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient(context),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 74),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                AppConstants.appName,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Messages',
                              color: Colors.white,
                              icon: Badge(
                                label: Text('$unreadChats'),
                                isLabelVisible: unreadChats > 0,
                                child: const Icon(Icons.chat_bubble_outline),
                              ),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const MessagesScreen(),
                                ),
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
                        const SizedBox(height: 6),
                        Text(
                          company.companyName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _HeroBadge(
                              icon: company.verified
                                  ? Icons.verified
                                  : Icons.hourglass_top,
                              label: company.verified
                                  ? 'Verified'
                                  : 'Verification pending',
                            ),
                            _HeroBadge(
                              icon: company.isPremium
                                  ? Icons.workspace_premium
                                  : Icons.person_outline,
                              iconColor: company.isPremium
                                  ? const Color(0xFFFACC15)
                                  : Colors.white,
                              label: company.isPremium
                                  ? 'Premium Plan'
                                  : 'Free Plan',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 142),
                    child: Row(
                      children: [
                        StatCard(
                          label: 'Active Listings',
                          value: active,
                          icon: Icons.work_outline,
                          accent: cs.primary,
                        ),
                        const SizedBox(width: 10),
                        StatCard(
                          label: 'Applicants',
                          value: apps.companyApps.length,
                          icon: Icons.people_outline,
                          accent: const Color(0xFF7A3FC4),
                        ),
                        const SizedBox(width: 10),
                        StatCard(
                          label: 'To Review',
                          value: apps.companyCount(ApplicationStatus.pending),
                          icon: Icons.schedule,
                          accent: const Color(0xFFD97706),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CreateListingScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Create New Listing'),
                ),
                if (!company.isPremium) ...[
                  const SizedBox(height: 14),
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SubscriptionScreen(),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: cs.primary.withAlpha(24),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.workspace_premium_outlined,
                            color: cs.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$active of ${AppConstants.freeListingLimit} free listings in use',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Upgrade for unlimited listings, advanced filters, and analytics.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                      ],
                    ),
                  ),
                ],
                const SectionTitle('Recruitment Pipeline'),
                if (company.isPremium)
                  _Analytics(apps: apps)
                else
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SubscriptionScreen(),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lock_outline, color: cs.onSurfaceVariant),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Pipeline analytics are available on the Premium plan.',
                          ),
                        ),
                        Text(
                          'Upgrade',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                SectionTitle(
                  'Recent Applicants',
                  trailing: TextButton(
                    onPressed: () => onGoToTab(2),
                    child: const Text('See all'),
                  ),
                ),
                if (recent.isEmpty)
                  const EmptyState(
                    icon: Icons.people_outline,
                    title: 'No applicants yet',
                    message: 'Applications to your listings will appear here.',
                  )
                else
                  for (final a in recent)
                    AppCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ApplicantDetailScreen(applicationId: a.id),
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
                                  ),
                                ),
                                if (a.studentProgram.isNotEmpty)
                                  Text(
                                    '${a.studentProgram} • ${a.studentYearLevelLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                Text(
                                  a.internshipTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusChip(a.status),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;

  const _HeroBadge({
    required this.icon,
    required this.label,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(32),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(46)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Analytics extends StatelessWidget {
  final ApplicationProvider apps;

  const _Analytics({required this.apps});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = apps.companyApps.length;
    return AppCard(
      child: Column(
        children: [
          for (final s in ApplicationStatus.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      s.label,
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: total == 0 ? 0 : apps.companyCount(s) / total,
                        backgroundColor: cs.surfaceContainerHighest,
                        color: statusColor(s, dark: isDark),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 30,
                    child: Text(
                      '${apps.companyCount(s)}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
