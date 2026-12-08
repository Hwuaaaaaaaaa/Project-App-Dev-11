import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../repositories/completion_repository.dart';
import '../repositories/habit_repository.dart';
import '../services/streak_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/habit_card.dart';
import '../widgets/progress_card.dart';
import 'add_habit_screen.dart';
import 'edit_habit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.userId,
    required this.refreshSignal,
    required this.onChanged,
    required this.onOpenProfile,
  });

  final int userId;
  final int refreshSignal;
  final VoidCallback onChanged;
  final VoidCallback onOpenProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HabitRepository _habitRepository;
  late final CompletionRepository _completionRepository;
  final _streakService = const StreakService();
  List<Habit> _habits = [];
  final Map<int, Set<String>> _dates = {};
  final Set<int> _busyIds = {};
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
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) _load();
  }

  Future<void> _load() async {
    try {
      final habits = await _habitRepository.getActiveHabits();
      final dateEntries = await Future.wait(
        habits.map((habit) => _completionRepository.datesForHabit(habit.id!)),
      );
      if (!mounted) return;
      setState(() {
        _habits = habits;
        _dates
          ..clear()
          ..addEntries([
            for (var index = 0; index < habits.length; index++)
              MapEntry(habits[index].id!, dateEntries[index]),
          ]);
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load your habits: $error';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({Habit? habit}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => habit == null
            ? AddHabitScreen(userId: widget.userId)
            : EditHabitScreen(habit: habit, userId: widget.userId),
      ),
    );
    if (saved == true && mounted) {
      await _load();
      widget.onChanged();
    }
  }

  Future<void> _toggle(Habit habit) async {
    final id = habit.id!;
    if (!_busyIds.add(id)) return;
    setState(() {});
    try {
      final today = DateTime.now();
      final completed =
          _dates[id]?.contains(HabitDateUtils.dateKey(today)) ?? false;
      if (completed) {
        await _completionRepository.undoCompletion(id, today);
      } else {
        await _completionRepository.markComplete(id, today);
      }
      await _load();
      widget.onChanged();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update completion: $error')),
        );
      }
    } finally {
      _busyIds.remove(id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _delete(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text(
          'Delete “${habit.name}” and its completion history? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final id = habit.id!;
    if (!_busyIds.add(id)) return;
    setState(() {});
    try {
      await _habitRepository.delete(id);
      await _load();
      widget.onChanged();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete habit: $error')),
        );
      }
    } finally {
      _busyIds.remove(id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayKey = HabitDateUtils.dateKey(DateTime.now());
    final completedCount = _habits
        .where((habit) => _dates[habit.id]?.contains(todayKey) ?? false)
        .length;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _habits.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Couldn’t load your habits',
        message: _error!,
        action: FilledButton.tonal(
          onPressed: _load,
          child: const Text('Retry'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _greeting(),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Profile',
                        onPressed: widget.onOpenProfile,
                        icon: const Icon(
                          Icons.account_circle_outlined,
                          color: AppColors.green,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    HabitDateUtils.displayDate(DateTime.now()),
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 20),
                  ProgressCard(
                    totalHabits: _habits.length,
                    completedHabits: completedCount,
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your habits',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${_habits.length} active',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_habits.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.spa_rounded,
                title: 'Start with one small step',
                message: 'Create your first habit and make progress one day at a time.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverList.separated(
                itemCount: _habits.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final habit = _habits[index];
                  final dates = _dates[habit.id] ?? const <String>{};
                  return HabitCard(
                    habit: habit,
                    completed: dates.contains(todayKey),
                    streak: _streakService.currentStreak(dates),
                    busy: _busyIds.contains(habit.id),
                    onToggle: () => _toggle(habit),
                    onEdit: () => _openForm(habit: habit),
                    onDelete: () => _delete(habit),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
