import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/habit_model.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart' as notification_service;
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../widgets/habit_card.dart';
import 'add_habit_screen.dart';
import 'habit_stats_screen.dart';
import 'home_screen.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  final StorageService _storageService = StorageService();
  List<Habit> _habits = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  Future<void> _loadHabits() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final habits = await StorageService().getHabits();
      setState(() {
        _habits = habits;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to load habits')));
      }
    }
  }

  Future<void> _refreshHabits() async {
    await _loadHabits();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _toggleHabitCompletion(Habit habit) async {
    try {
      final today = DateTime.now();
      final completedToday = habit.completedDates.any(
        (d) => _isSameDay(d, today),
      );

      final updatedDates = List<DateTime>.from(habit.completedDates);

      if (completedToday) {
        updatedDates.removeWhere((d) => _isSameDay(d, today));
        HapticFeedback.selectionClick();
      } else {
        updatedDates.add(today);
        HapticFeedback.lightImpact();
      }

      final updatedHabit = habit.copyWith(
        completedDates: updatedDates,
        streak: habit.computeCurrentStreak(updatedDates),
        updatedAt: DateTime.now(),
      );

      await _storageService.updateHabit(updatedHabit);
      await _loadHabits();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to update habit')));
      }
    }
  }

  Future<void> _editHabit(Habit habit) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddHabitScreen(habit: habit)),
    );

    if (result == true) {
      await _loadHabits();
      // Schedule notifications after editing a habit
      await notification_service.NotificationService()
          .forceRescheduleAllNotifications();
      final habits = await _storageService.getHabits();
      await notification_service.NotificationService()
          .scheduleAllHabitNotifications(habits, forceReschedule: true);

      // Refresh home screen to show updated data
      onHomeScreenRefresh?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final completedToday = _habits.where((h) => h.isCompletedToday()).length;
    final motivation = _motivationMessage(completedToday, _habits.length);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refreshHabits,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildHeader(),
                        const SizedBox(height: 20),
                        _buildMotivationCard(motivation),
                        const SizedBox(height: 12),
                        _buildProgressCard(completedToday, _habits.length),
                        const SizedBox(height: 24),
                      ]),
                    ),
                  ),

                  _habits.isEmpty
                      ? SliverFillRemaining(
                          hasScrollBody: false,
                          child: _emptyState(),
                        )
                      : SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                          sliver: SliverGrid(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final habit = _habits[index];
                              return HabitCard(
                                habit: habit,
                                onTap: () => _editHabit(habit),
                                onLongPress: () => _editHabit(habit),
                                onToggleComplete: () =>
                                    _toggleHabitCompletion(habit),
                              );
                            }, childCount: _habits.length),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 16,
                                  crossAxisSpacing: 16,
                                  childAspectRatio: 0.85,
                                ),
                          ),
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Habits',
                style: AppTextStyles.headerLarge.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Consistency beats motivation',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),

          // Test Notification Button

          // child: IconButton(
          //   icon: Icon(
          //     Icons.notifications_active_rounded,
          //     color: AppColors.accent,
          //   ),
          //   onPressed: () async {
          //     // Test notification
          //     await notification_service.NotificationService()
          //         .testNotification();
          //   },
          // ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(Icons.bar_chart_rounded, color: AppColors.primary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HabitStatsScreen()),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(Icons.add_alarm, color: AppColors.primary, size: 28),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddHabitScreen()),
              );

              if (result == true) {
                await _loadHabits();
                // Schedule notifications after adding a new habit
                await notification_service.NotificationService()
                    .forceRescheduleAllNotifications();
                final habits = await _storageService.getHabits();
                await notification_service.NotificationService()
                    .scheduleAllHabitNotifications(
                      habits,
                      forceReschedule: true,
                    );

                // Refresh home screen to show updated data
                onHomeScreenRefresh?.call();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMotivationCard(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _motivationMessage(int completed, int total) {
    if (total == 0) return 'Start with one small habit today.';
    if (completed == 0) return 'A small start beats no start. You’ve got this.';
    if (completed == total) return 'Perfect day — all habits done. Great work!';
    if (completed >= (total / 2).ceil()) {
      return 'More than halfway — keep the momentum.';
    }
    return 'Nice progress. One more habit makes a difference.';
  }

  Widget _buildProgressCard(int completed, int total) {
    final progress = total == 0 ? 0.0 : completed / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.grey[200],
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 8),
          Text(
            '$completed of $total habits completed',
            style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.track_changes_rounded,
              size: 64,
              color: AppColors.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 20),
            Text('No habits yet', style: AppTextStyles.headerSmall),
            const SizedBox(height: 8),
            Text(
              'Create your first habit and start building consistency',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}
