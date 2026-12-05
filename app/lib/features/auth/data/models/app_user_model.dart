import '../../domain/entities/app_user.dart';

/// Traduce el JSON del backend (Laravel o .NET) a la entidad del dominio y de vuelta.
abstract final class AppUserModel {
  static AppUser fromJson(Map<String, dynamic> json) {
    final role = '${json['role'] ?? json['rol'] ?? 'driver'}'.toLowerCase();
    final vehicle = json['vehicle'];
    return AppUser(
      id: '${json['id']}',
      name: '${json['name'] ?? json['full_name'] ?? ''}'.trim(),
      email: '${json['email'] ?? ''}',
      role: role == 'supervisor' ? UserRole.supervisor : UserRole.driver,
      phone: json['phone'] as String?,
      vehiclePlate: (json['vehicle_plate'] ?? (vehicle is Map ? vehicle['plate'] : null)) as String?,
      company: json['company'] is Map ? (json['company'] as Map)['name'] as String? : json['company'] as String?,
    );
  }

  static Map<String, dynamic> toJson(AppUser u) => {
        'id': u.id,
        'name': u.name,
        'email': u.email,
        'role': u.role.name,
        'phone': u.phone,
        'vehicle_plate': u.vehiclePlate,
        'company': u.company,
      };
}
