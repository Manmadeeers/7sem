import 'package:equatable/equatable.dart';

enum UserRole {
  customer('Customer'),
  manager('Manager'),
  admin('Administrator');

  const UserRole(this.label);

  final String label;

  bool get canManageProducts => this == manager || this == admin;
}

class ShopUser extends Equatable {
  const ShopUser({
    required this.id,
    required this.name,
    required this.role,
    this.email = '',
    this.photoUrl,
  });

  final String id;
  final String name;
  final UserRole role;
  final String email;
  final String? photoUrl;

  @override
  List<Object?> get props => [id, name, role, email, photoUrl];

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'role': role.name,
    'email': email,
    'photoUrl': photoUrl,
  };

  factory ShopUser.fromMap(Map<dynamic, dynamic> map) {
    return ShopUser(
      id: map['id'] as String,
      name: (map['name'] ?? map['displayName']) as String,
      role: UserRole.values.byName(map['role'] as String),
      email: map['email'] as String? ?? '',
      photoUrl: map['photoUrl'] as String?,
    );
  }

  factory ShopUser.fromFirestore(String id, Map<String, dynamic> map) {
    return ShopUser.fromMap({...map, 'id': id});
  }
}

const seededUsers = <ShopUser>[
  ShopUser(id: 'anna', name: 'Anna', role: UserRole.customer),
  ShopUser(id: 'max', name: 'Max', role: UserRole.manager),
  ShopUser(id: 'root', name: 'Admin', role: UserRole.admin),
];
