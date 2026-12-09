import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import 'edit_company_profile_screen.dart';
import 'subscription_screen.dart';

class CompanyProfileTab extends StatelessWidget {
  const CompanyProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AuthProvider>().company;
    if (c == null) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(child: CompanyAvatar(name: c.companyName, size: 78)),
        const SizedBox(height: 12),
        Text(
          c.companyName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            TagChip(
              c.verified ? 'Verified' : 'Verification pending',
              icon: c.verified ? Icons.verified_outlined : Icons.hourglass_top,
            ),
            TagChip(
              c.isPremium ? 'Premium plan' : 'Free plan',
              icon: c.isPremium
                  ? Icons.workspace_premium_outlined
                  : Icons.person_outline,
            ),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EditCompanyProfileScreen()),
          ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit Company Profile'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
          ),
          icon: const Icon(Icons.workspace_premium_outlined),
          label: const Text('Subscription Plans'),
        ),
        const SectionTitle('About the company'),
        Text(c.description, style: const TextStyle(height: 1.45)),
        const SectionTitle('Details'),
        AppCard(
          child: Column(
            children: [
              InfoRow(icon: Icons.mail_outline, label: 'Email', value: c.email),
              InfoRow(
                icon: Icons.category_outlined,
                label: 'Industry',
                value: c.industry,
              ),
              InfoRow(
                icon: Icons.place_outlined,
                label: 'Location',
                value: c.fullLocation,
              ),
              InfoRow(
                icon: Icons.phone_outlined,
                label: 'Contact number',
                value: c.contactNumber,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
