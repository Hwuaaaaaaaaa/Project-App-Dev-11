import 'package:flutter/material.dart';

import '../models/habit.dart';
import 'add_habit_screen.dart';

class EditHabitScreen extends StatelessWidget {
  const EditHabitScreen({super.key, required this.habit, required this.userId});

  final Habit habit;
  final int userId;

  @override
  Widget build(BuildContext context) =>
      AddHabitScreen(habit: habit, userId: userId);
}
