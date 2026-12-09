import '../models/internship.dart';
import '../models/student_profile.dart';

/// Result of scoring how well an [Internship] matches a [StudentProfile].
class InternshipMatch {
  /// Overall compatibility score from 0 to 100.
  final int score;
  final bool programMatched;
  final bool openToAllPrograms;
  final bool cityMatched;
  final bool isRemote;
  final List<String> matchedSkills;
  final int totalRequiredSkills;

  const InternshipMatch({
    required this.score,
    required this.programMatched,
    required this.openToAllPrograms,
    required this.cityMatched,
    required this.isRemote,
    required this.matchedSkills,
    required this.totalRequiredSkills,
  });

  bool get isStrongMatch => score >= 70;
  bool get isGoodMatch => score >= 45;
}

/// Computes a 0–100 recommendation score comparing [internship] against
/// [student]'s normalized profile (`program`, `skills`, and `preferredCity`).
///
/// Scoring breakdown:
///   - Program match:        40 pts (20 pts if listing accepts any program)
///   - Skill overlap:        40 pts (20 pts if listing specifies no skills)
///   - City / remote fit:    20 pts (10 pts if student has no preferred city)
InternshipMatch matchInternship(Internship internship, StudentProfile student) {
  // 1. Academic program (40 points)
  final openToAll = internship.preferredPrograms.isEmpty;
  final programMatched = !openToAll &&
      internship.preferredPrograms.any(
        (p) => p.toLowerCase() == student.program.toLowerCase(),
      );
  final int programPoints;
  if (programMatched) {
    programPoints = 40;
  } else if (openToAll) {
    programPoints = 20;
  } else {
    programPoints = 0;
  }

  // 2. Skills overlap (40 points)
  final studentSkillSet =
      student.skills.map((s) => s.trim().toLowerCase()).where((s) => s.isNotEmpty).toSet();
  final matchedSkills = <String>[
    for (final skill in internship.skills)
      if (studentSkillSet.contains(skill.trim().toLowerCase())) skill,
  ];
  final int skillPoints;
  if (internship.skills.isEmpty) {
    skillPoints = 20;
  } else {
    skillPoints = ((matchedSkills.length / internship.skills.length) * 40).round();
  }

  // 3. Preferred city or remote arrangement (20 points)
  final isRemote = internship.arrangement == Arrangement.remote ||
      internship.city.trim().toLowerCase() == 'remote';
  final cityMatched = isRemote ||
      (student.preferredCity.trim().isNotEmpty &&
          internship.city.trim().toLowerCase() ==
              student.preferredCity.trim().toLowerCase());
  final int cityPoints;
  if (cityMatched) {
    cityPoints = 20;
  } else if (student.preferredCity.trim().isEmpty) {
    cityPoints = 10;
  } else {
    cityPoints = 0;
  }

  final total = (programPoints + skillPoints + cityPoints).clamp(0, 100);
  return InternshipMatch(
    score: total,
    programMatched: programMatched,
    openToAllPrograms: openToAll,
    cityMatched: cityMatched,
    isRemote: isRemote,
    matchedSkills: matchedSkills,
    totalRequiredSkills: internship.skills.length,
  );
}
