enum UserRole { student, employer }

class AppUser {
  final String id;
  final String email;
  final UserRole role;

  const AppUser({required this.id, required this.email, required this.role});
}
