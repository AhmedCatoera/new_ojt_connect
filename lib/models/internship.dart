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

class Internship {
  final String id;
  final String companyId;
  final String companyName;
  final String title;
  final String description;
  final String qualifications;
  final List<String> preferredPrograms;
  final List<String> skills;
  final String location;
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
    required this.location,
    required this.industry,
    required this.slots,
    required this.hours,
    required this.arrangement,
    required this.deadline,
    required this.postedAt,
    this.active = true,
  });

  bool get isExpired => DateTime.now().isAfter(
        DateTime(deadline.year, deadline.month, deadline.day, 23, 59, 59),
      );

  /// Only active, unexpired listings are shown to students.
  bool get isOpen => active && !isExpired;

  Internship copyWith({bool? active}) {
    return Internship(
      id: id,
      companyId: companyId,
      companyName: companyName,
      title: title,
      description: description,
      qualifications: qualifications,
      preferredPrograms: preferredPrograms,
      skills: skills,
      location: location,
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
