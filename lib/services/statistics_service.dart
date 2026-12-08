import '../models/habit.dart';
import '../repositories/completion_repository.dart';
import 'streak_service.dart';

class HabitStatistics {
  const HabitStatistics({
    required this.activeHabits,
    required this.totalCompletions,
    required this.todayPercentage,
    required this.weeklyCompletions,
    required this.currentBestStreak,
    required this.longestStreak,
  });

  final int activeHabits;
  final int totalCompletions;
  final int todayPercentage;
  final List<int> weeklyCompletions;
  final int currentBestStreak;
  final int longestStreak;
}

class StatisticsService {
  StatisticsService({
    required this.completionRepository,
    this.streakService = const StreakService(),
  });

  final CompletionRepository completionRepository;
  final StreakService streakService;

  Future<HabitStatistics> load(List<Habit> habits, {DateTime? now}) async {
    final date = now ?? DateTime.now();
    final today = DateTime(date.year, date.month, date.day);
    final completions = await completionRepository.getAll();
    final allDates = <int, Set<String>>{};
    for (final completion in completions) {
      allDates.putIfAbsent(completion.habitId, () => <String>{});
      allDates[completion.habitId]!.add(completion.completionDate);
    }

    final todayCount = await completionRepository.countCompletedOn(today);
    final weeklyStart = today.subtract(Duration(days: today.weekday - 1));
    final weeklyEnd = weeklyStart.add(const Duration(days: 6));
    final weeklyRows = await completionRepository.between(
      weeklyStart,
      weeklyEnd,
    );
    final weeklyCounts = List<int>.filled(7, 0);
    for (final completion in weeklyRows) {
      final completedDay = DateTime.parse(completion.completionDate);
      weeklyCounts[completedDay.weekday - 1]++;
    }

    var currentBest = 0;
    var longest = 0;
    for (final habit in habits) {
      final dates = allDates[habit.id] ?? const <String>{};
      final current = streakService.currentStreak(dates, today: today);
      final record = streakService.longestStreak(dates);
      if (current > currentBest) currentBest = current;
      if (record > longest) longest = record;
    }
    final percentage = habits.isEmpty
        ? 0
        : ((todayCount / habits.length) * 100).round();

    return HabitStatistics(
      activeHabits: habits.length,
      totalCompletions: completions.length,
      todayPercentage: percentage,
      weeklyCompletions: weeklyCounts,
      currentBestStreak: currentBest,
      longestStreak: longest,
    );
  }

}
