import '../core/format.dart';

enum Arrangement { onsite, hybrid, remote }

extension ArrangementLabel on Arrangement {
  String get label {
    switch (this) {
      case Arrangement.onsite:
        return 'Onsite';
      case Arrangement.hybrid:
        return 'Hybrid';
      case Arrangement.remote:
        return 'Remote';
    }
  }
}

/// Normalized internship listing stored in `internships/{id}`.
///
/// [companyName] is hydrated from `companies/{companyId}` and is not duplicated
/// in the `internships` collection.
class Internship {
  final String id;
  final String companyId;

  /// Hydrated from `companies/{companyId}` (not stored in `internships/{id}`).
  final String companyName;

  final String title;
  final String description;
  final String qualifications;
  final List<String> preferredPrograms;
  final List<String> skills;

  /// Standardized city/work location matching `AppConstants.cities`.
  final String city;

  /// Optional street / building / barangay details.
  final String address;

  final String industry;
  final int slots;
  final int hours;
  final Arrangement arrangement;
  final DateTime deadline;
  final DateTime postedAt;
  final bool active;

  const Internship({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.title,
    required this.description,
    required this.qualifications,
    required this.preferredPrograms,
    required this.skills,
    required this.city,
    this.address = '',
    required this.industry,
    required this.slots,
    required this.hours,
    required this.arrangement,
    required this.deadline,
    required this.postedAt,
    this.active = true,
  });

  String get fullLocation => formatLocation(city, address);

  bool get isExpired => DateTime.now().isAfter(
        DateTime(deadline.year, deadline.month, deadline.day, 23, 59, 59),
      );

  /// Only active, unexpired listings are shown to students.
  bool get isOpen => active && !isExpired;

  Internship copyWith({
    String? companyName,
    bool? active,
  }) {
    return Internship(
      id: id,
      companyId: companyId,
      companyName: companyName ?? this.companyName,
      title: title,
      description: description,
      qualifications: qualifications,
      preferredPrograms: preferredPrograms,
      skills: skills,
      city: city,
      address: address,
      industry: industry,
      slots: slots,
      hours: hours,
      arrangement: arrangement,
      deadline: deadline,
      postedAt: postedAt,
      active: active ?? this.active,
    );
  }
}
