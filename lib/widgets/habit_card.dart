import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../models/habit_model.dart';

class HabitCard extends StatelessWidget {
  final Habit habit;
  final VoidCallback? onToggleComplete;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const HabitCard({
    super.key,
    required this.habit,
    this.onToggleComplete,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = habit.isCompletedToday();
    final isMissed = !isCompleted && _isMissedToday(habit.targetTime);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
          border: Border.all(color: Colors.grey[200]!, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Icon + completion
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _habitIconContainer(habit.type),
                GestureDetector(
                  onTap: onToggleComplete,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCompleted
                          ? const Color(0xFF4CAF50)
                          : Colors.transparent,
                      border: Border.all(
                        color: isCompleted
                            ? const Color(0xFF4CAF50)
                            : Colors.grey[400]!,
                        width: 2,
                      ),
                    ),
                    child: isCompleted
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 16,
                          )
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Title
            Flexible(
              child: Text(
                habit.title,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isCompleted ? Colors.grey[600] : Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 6),

            // Target time
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formatTime(habit.targetTime),
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isMissed) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE74C3C).withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'MISSED',
                      style: AppTextStyles.caption.copyWith(
                        color: const Color(0xFFE74C3C),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),

            // Streak
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department,
                    color: AppColors.accent,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${habit.streak}',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= HELPERS =================

  Widget _habitIconContainer(HabitType type) {
    final color = _getHabitTypeColor(type);
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(_getHabitIcon(type), color: color, size: 20),
    );
  }

  Color _getHabitTypeColor(HabitType type) {
    switch (type) {
      case HabitType.wakeUp:
        return const Color(0xFFFFB74D);
      case HabitType.exercise:
        return const Color(0xFF4FC3F7);
      case HabitType.study:
        return const Color(0xFFBA68C8);
      case HabitType.drinkWater:
        return const Color(0xFF4DD0E1);
      case HabitType.medication:
        return const Color(0xFFFF8A65);
      case HabitType.custom:
        return AppColors.accent;
    }
  }

  IconData _getHabitIcon(HabitType type) {
    switch (type) {
      case HabitType.wakeUp:
        return Icons.wb_sunny;
      case HabitType.exercise:
        return Icons.fitness_center;
      case HabitType.study:
        return Icons.book;
      case HabitType.drinkWater:
        return Icons.water_drop;
      case HabitType.medication:
        return Icons.medication;
      case HabitType.custom:
        return Icons.star;
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  bool _isMissedToday(TimeOfDay target) {
    final now = DateTime.now();
    final targetDt = DateTime(now.year, now.month, now.day, target.hour, target.minute);
    // "Missed" only after 30 minutes past target time.
    return now.isAfter(targetDt.add(const Duration(minutes: 30)));
  }
}
