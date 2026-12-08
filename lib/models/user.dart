class User {
  const User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.createdAt,
  });

  final int id;
  final String fullName;
  final String email;
  final String createdAt;

  factory User.fromMap(Map<String, Object?> map) => User(
    id: map['id'] as int,
    fullName: map['full_name'] as String,
    email: map['email'] as String,
    createdAt: map['created_at'] as String,
  );
}
