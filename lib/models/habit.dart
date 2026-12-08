class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.color,
    required this.createdAt,
    required this.isArchived,
    this.userId,
  });

  final int? id;
  final String name;
  final String description;
  final String category;
  final int color;
  final String createdAt;
  final bool isArchived;
  final int? userId;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'description': description,
    'category': category,
    'color': color.toString(),
    'created_at': createdAt,
    'is_archived': isArchived ? 1 : 0,
    'user_id': userId,
  };

  factory Habit.fromMap(Map<String, Object?> map) => Habit(
    id: map['id'] as int,
    name: map['name'] as String,
    description: map['description'] as String? ?? '',
    category: map['category'] as String? ?? 'Other',
    color: int.tryParse(map['color'] as String? ?? '') ?? 0xFF2A9D8F,
    createdAt: map['created_at'] as String,
    isArchived: (map['is_archived'] as int? ?? 0) == 1,
    userId: map['user_id'] as int?,
  );
}
