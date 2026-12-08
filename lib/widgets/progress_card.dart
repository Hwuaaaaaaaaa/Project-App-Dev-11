import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.totalHabits,
    required this.completedHabits,
  });

  final int totalHabits;
  final int completedHabits;

  @override
  Widget build(BuildContext context) {
    final progress = totalHabits == 0 ? 0.0 : completedHabits / totalHabits;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Today’s progress',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(AppColors.green),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$completedHabits of $totalHabits habits completed',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
