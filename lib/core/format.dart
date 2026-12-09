const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return formatDate(d);
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final list = parts.toList();
  if (list.length == 1) return list.first[0].toUpperCase();
  return (list.first[0] + list.last[0]).toUpperCase();
}

String formatFullName({
  required String firstName,
  String middleName = '',
  required String lastName,
  String suffix = '',
}) {
  final parts = [
    firstName.trim(),
    middleName.trim(),
    lastName.trim(),
    suffix.trim(),
  ].where((p) => p.isNotEmpty);
  return parts.join(' ');
}

String formatInitials(String firstName, String lastName) {
  final f = firstName.trim();
  final l = lastName.trim();
  if (f.isNotEmpty && l.isNotEmpty) return (f[0] + l[0]).toUpperCase();
  return initialsOf('$f $l');
}

String formatYearLevel(int year) {
  switch (year) {
    case 1:
      return '1st Year';
    case 2:
      return '2nd Year';
    case 3:
      return '3rd Year';
    case 4:
      return '4th Year';
    case 5:
      return '5th Year';
    default:
      return year > 0 ? 'Year $year' : '';
  }
}

String formatLocation(String city, [String address = '']) {
  final a = address.trim();
  final c = city.trim();
  if (a.isEmpty) return c;
  if (c.isEmpty) return a;
  return '$a, $c';
}

/// Trims, drops empties, and deduplicates skills case-insensitively while
/// keeping the first casing entered.
List<String> normalizeSkills(Iterable<String> raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final item in raw) {
    final clean = item.trim();
    if (clean.isEmpty) continue;
    final key = clean.toLowerCase();
    if (seen.add(key)) result.add(clean);
  }
  return result;
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
