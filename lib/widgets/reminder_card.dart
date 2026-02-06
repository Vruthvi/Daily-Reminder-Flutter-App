import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../models/reminder_model.dart';

class ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final VoidCallback? onToggleComplete;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMenuTap;

  const ReminderCard({
    super.key,
    required this.reminder,
    this.onToggleComplete,
    this.onTap,
    this.onLongPress,
    this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    Color priorityColor;
    switch (reminder.priority) {
      case ReminderPriority.urgent:
        priorityColor = const Color(0xFFE74C3C);
        break;
      case ReminderPriority.important:
        priorityColor = const Color(0xFFF39C12);
        break;
      default:
        priorityColor = const Color(0xFF3498DB);
    }

    final completionColor = const Color(0xFF4CAF50);
    final isOverdue =
        !reminder.isCompleted && reminder.dateTime.isBefore(DateTime.now());
    final snoozedUntil = _parseSnoozedUntil(reminder);
    final isSnoozed =
        snoozedUntil != null && snoozedUntil.isAfter(DateTime.now());

    return Container(
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              color: reminder.isCompleted ? completionColor : priorityColor,
            ),
            Expanded(
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: onToggleComplete,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 28,
                              height: 28,
                              margin: const EdgeInsets.only(top: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: reminder.isCompleted
                                      ? completionColor
                                      : Colors.grey[400]!,
                                  width: 2,
                                ),
                                color: reminder.isCompleted
                                    ? completionColor.withOpacity(0.1)
                                    : Colors.transparent,
                              ),
                              child: reminder.isCompleted
                                  ? Icon(
                                      Icons.check_rounded,
                                      color: completionColor,
                                      size: 18,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reminder.displayTitle,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    decoration: reminder.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: reminder.isCompleted
                                        ? Colors.grey[500]
                                        : Colors.black87,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (reminder.displaySubtitle != null &&
                                    reminder.displaySubtitle!
                                        .trim()
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    reminder.displaySubtitle!,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: Colors.grey[600],
                                      height: 1.25,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (onMenuTap != null)
                            IconButton(
                              onPressed: onMenuTap,
                              icon: const Icon(Icons.more_vert_rounded),
                              splashRadius: 18,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              color: Colors.grey[700],
                              tooltip: 'More',
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // ========= WRAP CHIPS =========
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (isOverdue)
                            _metaChip(
                              icon: Icons.error_outline_rounded,
                              iconColor: Colors.redAccent,
                              text: 'MISSED',
                              textColor: Colors.redAccent,
                              backgroundColor: Colors.redAccent.withOpacity(
                                0.08,
                              ),
                            ),
                          if (isSnoozed)
                            _metaChip(
                              icon: Icons.snooze_rounded,
                              iconColor: AppColors.warning,
                              text:
                                  'SNOOZED ${DateFormat('h:mm a').format(snoozedUntil)}',
                              textColor: AppColors.warning,
                              backgroundColor: AppColors.warning.withOpacity(
                                0.10,
                              ),
                            ),
                          if (reminder.type != ReminderType.general)
                            _metaChip(
                              icon: _getTypeIcon(reminder.type),
                              iconColor: AppColors.accent,
                              text: reminder.type.name
                                  .replaceAllMapped(
                                    RegExp(r'([a-z])([A-Z])'),
                                    (m) => '${m[1]} ${m[2]}',
                                  )
                                  .toUpperCase(),
                              textColor: AppColors.accent,
                              backgroundColor: AppColors.accent.withOpacity(
                                0.08,
                              ),
                            ),
                          _metaChip(
                            icon: Icons.access_time_rounded,
                            iconColor: isOverdue
                                ? Colors.redAccent
                                : AppColors.primary,
                            text: _formatDateTime(reminder.dateTime),
                            textColor: isOverdue
                                ? Colors.redAccent
                                : AppColors.primary,
                            backgroundColor: isOverdue
                                ? Colors.redAccent.withOpacity(0.08)
                                : AppColors.primary.withOpacity(0.08),
                          ),
                          _metaChip(
                            icon: _getCategoryIcon(reminder.category),
                            iconColor: Colors.grey[700]!,
                            text: reminder.category.name.toUpperCase(),
                            textColor: Colors.grey[700]!,
                            backgroundColor: Colors.grey[100]!,
                          ),
                          if (reminder.repeatOption != RepeatOption.none)
                            _metaChip(
                              icon: Icons.repeat_rounded,
                              iconColor: Colors.grey[700]!,
                              text: reminder.repeatOption.name.toUpperCase(),
                              textColor: Colors.grey[700]!,
                              backgroundColor: Colors.grey[100]!,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaChip({
    required IconData icon,
    required Color iconColor,
    required String text,
    required Color textColor,
    required Color backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTextStyles.caption.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(ReminderCategory category) {
    switch (category) {
      case ReminderCategory.personal:
        return Icons.person;
      case ReminderCategory.study:
        return Icons.school;
      case ReminderCategory.work:
        return Icons.work;
      case ReminderCategory.health:
        return Icons.favorite;
      case ReminderCategory.bills:
        return Icons.receipt;
      case ReminderCategory.family:
        return Icons.people;
    }
  }

  IconData _getTypeIcon(ReminderType type) {
    switch (type) {
      case ReminderType.medicine:
        return Icons.medication_rounded;
      case ReminderType.billPayment:
        return Icons.receipt_long_rounded;
      case ReminderType.exam:
        return Icons.school_rounded;
      case ReminderType.assignment:
        return Icons.assignment_rounded;
      case ReminderType.meeting:
        return Icons.groups_rounded;
      case ReminderType.birthday:
        return Icons.cake_rounded;
      case ReminderType.anniversary:
        return Icons.favorite_rounded;
      case ReminderType.travel:
        return Icons.flight_takeoff_rounded;
      case ReminderType.general:
        return Icons.notifications_active_rounded;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final date = dateTime;
    String dayOfWeek = DateFormat('EEE').format(date);
    String monthDay = DateFormat('dd MMM').format(date);
    String time = DateFormat('h:mm a').format(date);
    return '$dayOfWeek, $monthDay • $time';
  }

  DateTime? _parseSnoozedUntil(Reminder reminder) {
    final raw = reminder.meta['snoozedUntil'];
    if (raw == null) return null;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
