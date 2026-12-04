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
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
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
                            } else {
                              _toggle(context, l);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'view',
                              child: Text('View applicants'),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(
                                l.active ? 'Close listing' : 'Reopen listing',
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
                        TagChip(l.location, icon: Icons.place_outlined),
                        TagChip(l.arrangement.label),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.people_outline,
                            size: 16, color: Colors.grey.shade700),
                        const SizedBox(width: 5),
                        Text(
                          '${apps.forListing(l.id).length} applicant(s)',
                          style: TextStyle(color: Colors.grey.shade800),
                        ),
                        const Spacer(),
                        Text(
                          'Deadline ${formatDate(l.deadline)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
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
    final String label;
    final Color color;
    if (!listing.active) {
      label = 'Closed';
      color = Colors.grey.shade700;
    } else if (listing.isExpired) {
      label = 'Expired';
      color = Colors.orange.shade800;
    } else {
      label = 'Active';
      color = const Color(0xFF1B8A4B);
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
