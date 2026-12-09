import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/subscription.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../shared/access_denied.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  Future<void> _upgrade(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Upgrade to Premium'),
        content: const Text(
          'Payment processing is not connected yet. For this demo, confirming '
          'will switch your account to Premium without charging anything.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Upgrade'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error =
        await context.read<AuthProvider>().upgradePlan(SubscriptionPlan.premium);
    if (!context.mounted) return;
    showSnack(
      context,
      error ?? 'You are now on the Premium plan',
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isEmployer) return const AccessDeniedScreen();
    final isPremium = auth.company?.isPremium ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Subscription')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Students always use OJTConnect for free. Plans are for companies that need more recruitment tools.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          _PlanCard(
            name: 'Free Employer',
            price: 'PHP 0',
            current: !isPremium,
            features: const [
              'Create a company profile',
              'Up to ${AppConstants.freeListingLimit} active internship listings',
              'View submitted applications',
              'Review student profiles and resumes',
              'Update application statuses',
            ],
          ),
          _PlanCard(
            name: 'Premium Employer',
            price: 'PHP ${AppConstants.premiumPricePhp.toStringAsFixed(0)} / month',
            highlighted: true,
            current: isPremium,
            features: const [
              'Unlimited active internship listings',
              'Advanced applicant filtering',
              'Manage larger volumes of applications',
              'Recruitment analytics',
              'Expanded applicant management tools',
            ],
            action: isPremium
                ? null
                : LoadingButton(
                    label: 'Upgrade to Premium',
                    loading: auth.busy,
                    onPressed: () => _upgrade(context),
                  ),
          ),
          Text(
            'Pricing shown is a placeholder until a payment provider is chosen.',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String name;
  final String price;
  final List<String> features;
  final bool current;
  final bool highlighted;
  final Widget? action;

  const _PlanCard({
    required this.name,
    required this.price,
    required this.features,
    required this.current,
    this.highlighted = false,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final primary = cs.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlighted ? primary : AppTheme.cardBorder(context),
          width: highlighted ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              if (current) const TagChip('Current plan', icon: Icons.check),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            price,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
          const SizedBox(height: 12),
          for (final f in features)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, size: 18, color: Color(0xFF1B8A4B)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f)),
                ],
              ),
            ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}
