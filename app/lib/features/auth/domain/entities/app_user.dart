enum UserRole { driver, supervisor }

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.vehiclePlate,
    this.company,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? phone;
  final String? vehiclePlate;
  final String? company;

  bool get isSupervisor => role == UserRole.supervisor;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }
}
