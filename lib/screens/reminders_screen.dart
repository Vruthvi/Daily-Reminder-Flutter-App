import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../models/reminder_model.dart';
import '../widgets/reminder_card.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart' as notification_service;
import 'add_reminder_screen.dart';
import 'home_screen.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StorageService _storageService = StorageService();
  List<Reminder> allReminders = [];
  bool isLoading = true;
  StreamSubscription? _dataChangedSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadReminders();
    _dataChangedSub = notification_service.NotificationService()
        .dataChangedStream
        .listen((_) {
          if (mounted) _loadReminders();
        });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _dataChangedSub?.cancel();
    super.dispose();
  }

  Future<void> _loadReminders() async {
    final reminders = await _storageService.getReminders();
    setState(() {
      allReminders = reminders;
      isLoading = false;
    });
  }

  Future<void> _refreshReminders() async {
    setState(() => isLoading = true);
    await _loadReminders();
    // Notifications are now handled by the home screen's refresh
  }

  Future<void> _toggleCompleted(Reminder reminder) async {
    final isCompleting = !reminder.isCompleted;
    final updatedMeta = Map<String, dynamic>.from(reminder.meta);
    if (isCompleting) {
      updatedMeta.remove('snoozedUntil');
      updatedMeta.remove('snoozeMinutes');
    }
    final updated = reminder.copyWith(
      isCompleted: isCompleting,
      completedAt: isCompleting ? DateTime.now() : null,
      meta: updatedMeta,
      updatedAt: DateTime.now(),
    );

    if (updated.isCompleted) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }

    await _storageService.updateReminder(updated);

    if (isCompleting) {
      await notification_service.NotificationService()
          .cancelReminderNotificationChain(reminderId: updated.id);
    }

    if (isCompleting) {
      final nextDateTime = _getNextOccurrenceDateTime(updated);
      if (nextDateTime != null) {
        final nextReminder = updated.copyWith(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          dateTime: nextDateTime,
          isCompleted: false,
          completedAt: null,
          isNotified: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await _storageService.addReminder(nextReminder);
      }
    }

    await _loadReminders();
    if (!mounted) return;
    setState(() {
      final index = allReminders.indexWhere((r) => r.id == reminder.id);
      if (index != -1) {
        allReminders[index] = updated;
      }
    });
  }

  DateTime? _getNextOccurrenceDateTime(Reminder reminder) {
    final dateTime = reminder.dateTime;
    switch (reminder.repeatOption) {
      case RepeatOption.none:
        return null;
      case RepeatOption.daily:
        return dateTime.add(const Duration(days: 1));
      case RepeatOption.weekly:
        return dateTime.add(const Duration(days: 7));
      case RepeatOption.monthly:
        return DateTime(
          dateTime.year,
          dateTime.month + 1,
          dateTime.day,
          dateTime.hour,
          dateTime.minute,
        );
    }
  }

  Future<void> _editReminder(Reminder reminder) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddReminderScreen(reminder: reminder)),
    );

    if (result == true) {
      await _loadReminders();
      // Force reschedule notifications after editing a reminder
      await notification_service.NotificationService()
          .forceRescheduleAllNotifications();
      final storage = StorageService();
      final reminders = await storage.getReminders();
      await notification_service.NotificationService()
          .scheduleAllReminderNotifications(reminders, forceReschedule: true);

      // Refresh home screen to show updated data
      onHomeScreenRefresh?.call();
    }
  }

  Future<void> _confirmToggleCompleted(Reminder reminder) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isCompleting = !reminder.isCompleted;
        return AlertDialog(
          title: Text(
            isCompleting ? 'Mark as complete?' : 'Mark as incomplete?',
          ),
          content: Text(
            isCompleting
                ? 'Mark "${reminder.title}" as completed?'
                : 'Mark "${reminder.title}" as not completed?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
    if (confirm == true) await _toggleCompleted(reminder);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Column(
          children: [
            // ===== STICKY HEADER =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reminders',
                          style: AppTextStyles.headerLarge.copyWith(
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'All your tasks in one place',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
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
                      icon: const Icon(
                        Icons.add_rounded,
                        color: AppColors.primary,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddReminderScreen(),
                          ),
                        ).then((result) async {
                          if (result == true) {
                            await _loadReminders();
                            // Force reschedule notifications after adding new reminder
                            await notification_service.NotificationService()
                                .forceRescheduleAllNotifications();
                            final storage = StorageService();
                            final reminders = await storage.getReminders();
                            await notification_service.NotificationService()
                                .scheduleAllReminderNotifications(
                                  reminders,
                                  forceReschedule: true,
                                );
                            onHomeScreenRefresh?.call();
                          }
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ===== STICKY TAB BAR =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(2),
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
                child: TabBar(
                  controller: _tabController,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.grey[600],
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelStyle: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                  tabs: const [
                    Tab(text: 'Today'),
                    Tab(text: 'Upcoming'),
                    Tab(text: 'Completed'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // ===== REMINDERS LIST =====
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildRemindersList('today'),
                        _buildRemindersList('upcoming'),
                        _buildRemindersList('completed'),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemindersList(String filter) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    List<Reminder> filteredReminders = [];

    switch (filter) {
      case 'today':
        filteredReminders = allReminders
            .where(
              (r) =>
                  r.dateTime.isAfter(todayStart) &&
                  r.dateTime.isBefore(todayEnd) &&
                  !r.isCompleted,
            )
            .toList();
        break;
      case 'upcoming':
        filteredReminders = allReminders
            .where((r) => r.dateTime.isAfter(todayEnd) && !r.isCompleted)
            .toList();
        break;
      case 'completed':
        filteredReminders = allReminders.where((r) => r.isCompleted).toList();
        break;
    }

    if (filteredReminders.isEmpty) return _emptyState(filter);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refreshReminders,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: filteredReminders.length,
        itemBuilder: (context, index) {
          final reminder = filteredReminders[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ReminderCard(
              reminder: reminder,
              onTap: () => _editReminder(reminder),
              onToggleComplete: () => _confirmToggleCompleted(reminder),
            ),
          );
        },
      ),
    );
  }

  Widget _emptyState(String filter) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_off_rounded,
              size: 56,
              color: AppColors.primary.withOpacity(0.55),
            ),
            const SizedBox(height: 20),
            Text(
              'No reminders yet',
              style: AppTextStyles.headerSmall.copyWith(
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              filter == 'today'
                  ? 'You have no reminders for today'
                  : filter == 'upcoming'
                  ? 'No upcoming reminders found'
                  : 'No completed reminders yet',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }
}
