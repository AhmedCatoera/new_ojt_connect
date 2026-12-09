enum SubscriptionPlan { free, premium }

/// Normalized employer subscription record stored in `subscriptions/{companyId}`.
class Subscription {
  final String companyId;
  final SubscriptionPlan plan;
  final DateTime updatedAt;

  const Subscription({
    required this.companyId,
    required this.plan,
    required this.updatedAt,
  });

  factory Subscription.free(String companyId) => Subscription(
        companyId: companyId,
        plan: SubscriptionPlan.free,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );

  bool get isPremium => plan == SubscriptionPlan.premium;

  Subscription copyWith({
    SubscriptionPlan? plan,
    DateTime? updatedAt,
  }) {
    return Subscription(
      companyId: companyId,
      plan: plan ?? this.plan,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
