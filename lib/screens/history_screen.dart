import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../repositories/completion_repository.dart';
import '../repositories/habit_repository.dart';
import '../services/streak_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_utils.dart';
import '../widgets/empty_state.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.userId,
    required this.refreshSignal,
  });

  final int userId;
  final int refreshSignal;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final HabitRepository _habitRepository;
  late final CompletionRepository _completionRepository;
  final _streakService = const StreakService();
  List<Habit> _habits = [];
  List<HabitCompletion> _completions = [];
  int? _selectedHabitId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _habitRepository = HabitRepository(userId: widget.userId);
    _completionRepository = CompletionRepository(userId: widget.userId);
    _load();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _habitRepository.getActiveHabits(),
        _completionRepository.getAll(),
      ]);
      final habits = results[0] as List<Habit>;
      final completions = results[1] as List<HabitCompletion>;
      if (!mounted) return;
      setState(() {
        _habits = habits;
        _completions = completions;
        if (_selectedHabitId != null &&
            !habits.any((habit) => habit.id == _selectedHabitId)) {
          _selectedHabitId = null;
        }
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load completion history: $error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyState(
        icon: Icons.history_rounded,
        title: 'History unavailable',
        message: _error!,
        action: FilledButton.tonal(
          onPressed: _load,
          child: const Text('Retry'),
        ),
      );
    }

    final visible = _selectedHabitId == null
        ? _completions
        : _completions
              .where((entry) => entry.habitId == _selectedHabitId)
              .toList();
    final selectedDates = _selectedHabitId == null
        ? <String>{}
        : _completions
              .where((entry) => entry.habitId == _selectedHabitId)
              .map((entry) => entry.completionDate)
              .toSet();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'History',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Every small win counts.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<int?>(
            initialValue: _selectedHabitId,
            decoration: const InputDecoration(
              labelText: 'Filter by habit',
              prefixIcon: Icon(Icons.filter_list_rounded),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('All habits'),
              ),
              ..._habits.map(
                (habit) => DropdownMenuItem<int?>(
                  value: habit.id,
                  child: Text(habit.name),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _selectedHabitId = value),
          ),
          if (_selectedHabitId != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StreakSummary(
                    label: 'Current streak',
                    days: _streakService.currentStreak(selectedDates),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StreakSummary(
                    label: 'Longest streak',
                    days: _streakService.longestStreak(selectedDates),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          if (visible.isEmpty)
            EmptyState(
              icon: Icons.event_note_rounded,
              title: _habits.isEmpty ? 'No habits yet' : 'No completions yet',
              message: _habits.isEmpty
                  ? 'Create a habit to start your history.'
                  : 'Completed habits will appear here.',
            )
          else
            ...visible.map(_completionTile),
        ],
      ),
    );
  }

  Widget _completionTile(HabitCompletion completion) {
    final habit = _habits.where((item) => item.id == completion.habitId);
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.paleGreen,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.check_rounded, color: AppColors.green),
        ),
        title: Text(
          habit.isNotEmpty ? habit.first.name : completion.habitName ?? 'Habit',
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${HabitDateUtils.displayShortDate(completion.completionDate)} · Completed',
          style: const TextStyle(color: AppColors.muted),
        ),
        trailing: const Icon(Icons.verified_rounded, color: AppColors.green),
      ),
    );
  }
}

class _StreakSummary extends StatelessWidget {
  const _StreakSummary({required this.label, required this.days});
  final String label;
  final int days;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 5),
        Text(
          '$days days',
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
