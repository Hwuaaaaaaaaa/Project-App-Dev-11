class HabitCompletion {
  const HabitCompletion({
    required this.id,
    required this.habitId,
    required this.completionDate,
    required this.createdAt,
    this.habitName,
  });

  final int? id;
  final int habitId;
  final String completionDate;
  final String createdAt;
  final String? habitName;

  factory HabitCompletion.fromMap(Map<String, Object?> map) =>
      HabitCompletion(
        id: map['id'] as int?,
        habitId: map['habit_id'] as int,
        completionDate: map['completion_date'] as String,
        createdAt: map['created_at'] as String,
        habitName: map['habit_name'] as String?,
      );
}
