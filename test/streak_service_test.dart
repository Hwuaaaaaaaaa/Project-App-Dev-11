import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/services/streak_service.dart';

void main() {
  const service = StreakService();

  test('current streak includes today and consecutive previous days', () {
    final streak = service.currentStreak(
      {'2026-01-30', '2026-01-31', '2026-02-01'},
      today: DateTime(2026, 2, 1),
    );

    expect(streak, 3);
  });

  test('current streak continues from yesterday but stops at a missed day', () {
    final streak = service.currentStreak(
      {'2026-02-01', '2026-01-31', '2026-01-29'},
      today: DateTime(2026, 2, 2),
    );

    expect(streak, 2);
  });

  test('longest streak spans month and year boundaries', () {
    final streak = service.longestStreak({
      '2025-12-30',
      '2025-12-31',
      '2026-01-01',
      '2026-01-04',
      '2026-01-05',
    });

    expect(streak, 3);
  });
}
