import '../utils/date_utils.dart';

class StreakService {
  const StreakService();

  int currentStreak(Set<String> completedDates, {DateTime? today}) {
    final now = today ?? DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!completedDates.contains(HabitDateUtils.dateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return _countBackward(completedDates, cursor);
  }

  int longestStreak(Set<String> completedDates) {
    if (completedDates.isEmpty) return 0;
    final dates = completedDates.map(DateTime.parse).toList()..sort();
    var longest = 1;
    var current = 1;
    for (var index = 1; index < dates.length; index++) {
      final previous = dates[index - 1];
      final date = dates[index];
      if (date.difference(previous).inDays == 1) {
        current++;
        if (current > longest) longest = current;
      } else if (date != previous) {
        current = 1;
      }
    }
    return longest;
  }

  int _countBackward(Set<String> dates, DateTime from) {
    var count = 0;
    var date = from;
    while (dates.contains(HabitDateUtils.dateKey(date))) {
      count++;
      date = date.subtract(const Duration(days: 1));
    }
    return count;
  }
}
