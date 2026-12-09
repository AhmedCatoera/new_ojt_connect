import '../core/format.dart';
import 'subscription.dart';

/// Normalized employer profile stored in `companies/{uid}`.
///
/// [email] is hydrated from `users/{uid}` and [subscription] from
/// `subscriptions/{uid}` — neither is duplicated in `companies/{uid}`.
class CompanyProfile {
  final String userId;
  final String companyName;

  /// Hydrated from `users/{uid}` (not stored in `companies/{uid}`).
  final String email;

  final String description;
  final String industry;

  /// Standardized city/work location matching `AppConstants.cities`.
  final String city;

  /// Optional street / building / barangay details.
  final String address;

  final String contactNumber;
  final bool verified;

  /// Hydrated from `subscriptions/{uid}` (not stored in `companies/{uid}`).
  final Subscription subscription;

  const CompanyProfile({
    required this.userId,
    required this.companyName,
    required this.email,
    required this.description,
    required this.industry,
    required this.city,
    this.address = '',
    this.contactNumber = '',
    this.verified = false,
    required this.subscription,
  });

  SubscriptionPlan get plan => subscription.plan;
  bool get isPremium => subscription.isPremium;
  String get fullLocation => formatLocation(city, address);

  CompanyProfile copyWith({
    String? companyName,
    String? email,
    String? description,
    String? industry,
    String? city,
    String? address,
    String? contactNumber,
    bool? verified,
    Subscription? subscription,
  }) {
    return CompanyProfile(
      userId: userId,
      companyName: companyName ?? this.companyName,
      email: email ?? this.email,
      description: description ?? this.description,
      industry: industry ?? this.industry,
      city: city ?? this.city,
      address: address ?? this.address,
      contactNumber: contactNumber ?? this.contactNumber,
      verified: verified ?? this.verified,
      subscription: subscription ?? this.subscription,
    );
  }
}
