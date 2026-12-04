enum SubscriptionPlan { free, premium }

class CompanyProfile {
  final String userId;
  final String companyName;
  final String email;
  final String description;
  final String industry;
  final String location;
  final String contact;
  final bool verified;
  final SubscriptionPlan plan;

  const CompanyProfile({
    required this.userId,
    required this.companyName,
    required this.email,
    required this.description,
    required this.industry,
    required this.location,
    this.contact = '',
    this.verified = false,
    this.plan = SubscriptionPlan.free,
  });

  bool get isPremium => plan == SubscriptionPlan.premium;

  CompanyProfile copyWith({
    String? companyName,
    String? description,
    String? industry,
    String? location,
    String? contact,
    bool? verified,
    SubscriptionPlan? plan,
  }) {
    return CompanyProfile(
      userId: userId,
      companyName: companyName ?? this.companyName,
      email: email,
      description: description ?? this.description,
      industry: industry ?? this.industry,
      location: location ?? this.location,
      contact: contact ?? this.contact,
      verified: verified ?? this.verified,
      plan: plan ?? this.plan,
    );
  }
}
