class UserModel {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final DateTime createdAt;

  const UserModel({
    required this.id, required this.name, required this.email,
    this.avatarUrl, required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id, 'name': name, 'email': email,
    'avatarUrl': avatarUrl, 'createdAt': createdAt.toIso8601String(),
  };

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
    id: map['id'], name: map['name'], email: map['email'],
    avatarUrl: map['avatarUrl'],
    createdAt: DateTime.parse(map['createdAt']),
  );
}
