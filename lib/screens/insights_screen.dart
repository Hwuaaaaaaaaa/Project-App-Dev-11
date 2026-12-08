import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../repositories/completion_repository.dart';
import '../repositories/habit_repository.dart';
import '../services/statistics_service.dart';
import '../utils/app_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/weekly_chart.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({
    super.key,
    required this.userId,
    required this.refreshSignal,
  });

  final int userId;
  final int refreshSignal;

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  late final HabitRepository _habitRepository;
  late final CompletionRepository _completionRepository;
  late final StatisticsService _statisticsService;
  HabitStatistics? _statistics;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _habitRepository = HabitRepository(userId: widget.userId);
    _completionRepository = CompletionRepository(userId: widget.userId);
    _statisticsService = StatisticsService(
      completionRepository: _completionRepository,
    );
    _load();
  }

  @override
  void didUpdateWidget(covariant InsightsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) _load();
  }

  Future<void> _load() async {
    try {
      final habits = await _habitRepository.getActiveHabits();
      final stats = await _statisticsService.load(habits);
      if (!mounted) return;
      setState(() {
        _statistics = stats;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to calculate insights: $error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyState(
        icon: Icons.insights_rounded,
        title: 'Insights unavailable',
        message: _error!,
        action: FilledButton.tonal(
          onPressed: _load,
          child: const Text('Retry'),
        ),
      );
    }

    final stats = _statistics!;
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: today.weekday - 1));
    final labels = List.generate(
      7,
      (index) => DateFormat('EE').format(monday.add(Duration(days: index))),
    );

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'Insights',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Your consistency, at a glance.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Active habits',
                  value: '${stats.activeHabits}',
                  color: AppColors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.done_all_rounded,
                  label: 'Completions',
                  value: '${stats.totalCompletions}',
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.today_rounded,
                  label: 'Today',
                  value: '${stats.todayPercentage}%',
                  color: const Color(0xFF4F8DCB),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Best current streak',
                  value: '${stats.currentBestStreak} days',
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MetricCard(
            icon: Icons.emoji_events_outlined,
            label: 'Longest streak',
            value: '${stats.longestStreak} days',
            color: const Color(0xFF7C6DD8),
            horizontal: true,
          ),
          const SizedBox(height: 18),
          WeeklyChart(values: stats.weeklyCompletions, labels: labels),
          if (stats.activeHabits == 0) ...[
            const SizedBox(height: 12),
            const Text(
              'Add a habit to start building your personal insights.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.horizontal = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool horizontal;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: horizontal
        ? Row(
            children: [
              _IconBadge(icon: icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricText(label: label, value: value),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IconBadge(icon: icon, color: color),
              const SizedBox(height: 16),
              _MetricText(label: label, value: value),
            ],
          ),
  );
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, size: 20, color: color),
  );
}

class _MetricText extends StatelessWidget {
  const _MetricText({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 21,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
    ],
  );
}
