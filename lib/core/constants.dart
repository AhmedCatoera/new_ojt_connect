class AppConstants {
  static const String appName = 'OJTConnect';
  static const String tagline = 'Find your internship. Track every step.';

  /// Cloudinary (free resume hosting). Fill these in from your Cloudinary
  /// dashboard: the cloud name, and the name of an *unsigned* upload preset.
  static const String cloudinaryCloudName = 'dmnvtuuw';
  static const String cloudinaryUploadPreset = 'ojt_connect';

  /// Run with `--dart-define=USE_MOCK=true` to use offline demo data instead
  /// of Firebase.
  static const bool useMock = bool.fromEnvironment('USE_MOCK');

  /// Free employer accounts can keep this many listings active at once.
  static const int freeListingLimit = 2;

  /// Resume upload rules (TC-16).
  static const int maxResumeBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedResumeExtensions = ['pdf', 'doc', 'docx'];

  static const double premiumPricePhp = 499;

  static const List<String> programs = [
    'BS Information Technology',
    'BS Computer Science',
    'BS Computer Engineering',
    'BS Information Systems',
    'BS Business Administration',
    'BS Accountancy',
    'BS Marketing',
    'BS Civil Engineering',
    'BS Electrical Engineering',
    'Other',
  ];

  static const List<String> yearLevels = [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
    '5th Year',
  ];

  static const List<String> industries = [
    'Information Technology',
    'Business and Management',
    'Marketing and Media',
    'Engineering',
    'Finance and Accounting',
    'Education',
    'Other',
  ];

  static const List<String> locations = [
    'Quezon City',
    'Manila',
    'Makati',
    'Taguig',
    'Cebu City',
    'Davao City',
    'Remote',
  ];
}
