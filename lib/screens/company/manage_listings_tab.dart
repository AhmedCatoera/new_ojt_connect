import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/internship.dart';
import '../../providers/application_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/internship_provider.dart';
import '../../widgets/common.dart';
import 'create_listing_screen.dart';
import 'listing_applicants_screen.dart';

class ManageListingsTab extends StatelessWidget {
  const ManageListingsTab({super.key});

  Future<void> _refresh(BuildContext context) async {
    final id = context.read<AuthProvider>().user?.id;
    if (id == null) return;
    await Future.wait([
      context.read<InternshipProvider>().loadCompanyListings(id),
      context.read<ApplicationProvider>().loadForCompany(id),
    ]);
  }

  Future<void> _toggle(BuildContext context, Internship l) async {
    final error =
        await context.read<InternshipProvider>().setActive(l.id, !l.active);
    if (!context.mounted) return;
    if (error != null) {
      showSnack(context, error, error: true);
    } else {
      showSnack(context, l.active ? 'Listing closed' : 'Listing reopened');
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    Internship l,
    int applicantCount,
  ) async {
    final warning = applicantCount > 0
        ? 'This listing has $applicantCount applicant(s). Deleting it '
            'permanently removes the listing (consider closing it instead if '
            'you want to keep full listing details).'
        : 'Permanently delete "${l.title}"? This action cannot be undone.';

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text(warning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              minimumSize: const Size(100, 44),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await context.read<InternshipProvider>().delete(l.id);
    if (!context.mounted) return;
    showSnack(
      context,
      error ?? 'Listing deleted',
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InternshipProvider>();
    final apps = context.watch<ApplicationProvider>();
    final listings = provider.companyListings;

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateListingScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Create Listing'),
          ),
          const SizedBox(height: 16),
          if (provider.companyLoading && listings.isEmpty)
            const SkeletonList(count: 3)
          else if (provider.companyError != null && listings.isEmpty)
            EmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load listings',
              message: provider.companyError!,
              action: OutlinedButton(
                onPressed: () => _refresh(context),
                child: const Text('Retry'),
              ),
            )
          else if (listings.isEmpty)
            const EmptyState(
              icon: Icons.work_outline,
              title: 'No listings yet',
              message: 'Publish your first internship so students can find it.',
            )
          else
            for (final l in listings)
              AppCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ListingApplicantsScreen(internship: l),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'view') {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ListingApplicantsScreen(internship: l),
                                ),
                              );
                            } else if (value == 'edit') {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      CreateListingScreen(existing: l),
                                ),
                              );
                            } else if (value == 'toggle') {
                              _toggle(context, l);
                            } else if (value == 'delete') {
                              _confirmDelete(
                                context,
                                l,
                                apps.forListing(l.id).length,
                              );
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'view',
                              child: Text('View applicants'),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit listing'),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(
                                l.active ? 'Close listing' : 'Reopen listing',
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Delete listing',
                                style: TextStyle(color: Colors.red.shade700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StateChip(listing: l),
                        TagChip(l.city, icon: Icons.place_outlined),
                        TagChip(l.arrangement.label),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${apps.forListing(l.id).length} applicant(s)',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Deadline ${formatDate(l.deadline)}',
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

class _StateChip extends StatelessWidget {
  final Internship listing;

  const _StateChip({required this.listing});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String label;
    final Color color;
    if (!listing.active) {
      label = 'Closed';
      color = Theme.of(context).colorScheme.onSurfaceVariant;
    } else if (listing.isExpired) {
      label = 'Expired';
      color = isDark ? const Color(0xFFF5B731) : Colors.orange.shade800;
    } else {
      label = 'Active';
      color = isDark ? const Color(0xFF4ADE80) : const Color(0xFF1B8A4B);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
