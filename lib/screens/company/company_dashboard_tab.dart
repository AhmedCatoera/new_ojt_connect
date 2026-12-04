import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../models/application.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/internship_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/status_widgets.dart';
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
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final company = context.watch<AuthProvider>().company;
    final listings = context.watch<InternshipProvider>().companyListings;
    final apps = context.watch<ApplicationProvider>();
    if (company == null) return const Center(child: CircularProgressIndicator());

    final active = listings.where((l) => l.isOpen).length;
    final recent = apps.companyApps.take(3).toList();

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            company.companyName,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TagChip(
                company.isPremium ? 'Premium plan' : 'Free plan',
                icon: company.isPremium
                    ? Icons.workspace_premium_outlined
                    : Icons.person_outline,
              ),
              const SizedBox(width: 8),
              if (!company.verified)
                const TagChip('Verification pending', icon: Icons.hourglass_top),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat(label: 'Active listings', value: active, icon: Icons.work_outline),
              const SizedBox(width: 10),
              _Stat(
                label: 'Applicants',
                value: apps.companyApps.length,
                icon: Icons.people_outline,
              ),
              const SizedBox(width: 10),
              _Stat(
                label: 'To review',
                value: apps.companyCount(ApplicationStatus.pending),
                icon: Icons.pending_actions_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateListingScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Create Listing'),
          ),
          if (!company.isPremium) ...[
            const SizedBox(height: 12),
            AppCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium_outlined, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$active of ${AppConstants.freeListingLimit} free listings in use',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Upgrade for unlimited listings, advanced filters, and analytics.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ],
          SectionTitle('Recruitment analytics'),
          if (company.isPremium)
            _Analytics(apps: apps)
          else
            AppCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, color: Colors.grey.shade600),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Analytics are available on the Premium plan.'),
                  ),
                  const Text(
                    'Upgrade',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          SectionTitle(
            'Recent applicants',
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
                    builder: (_) => ApplicantDetailScreen(applicationId: a.id),
                  ),
                ),
                child: Row(
                  children: [
                    AvatarCircle(name: a.studentName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.studentName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            a.internshipTitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          Text(
                            'Applied ${formatDate(a.appliedAt)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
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

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _Stat({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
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

class _Analytics extends StatelessWidget {
  final ApplicationProvider apps;

  const _Analytics({required this.apps});

  @override
  Widget build(BuildContext context) {
    final total = apps.companyApps.length;
    return AppCard(
      child: Column(
        children: [
          for (final s in ApplicationStatus.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(s.label, style: const TextStyle(fontSize: 13)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        minHeight: 10,
                        value: total == 0 ? 0 : apps.companyCount(s) / total,
                        backgroundColor: Colors.grey.shade200,
                        color: statusColor(s),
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
