import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart' as notification_service;
import '../models/reminder_model.dart';
import '../models/habit_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../services/storage_service.dart';
import 'settings_screen.dart';

VoidCallback? onHomeScreenRefresh;

enum TimelineType { habit, reminder, now }

class TimelineItem {
  final DateTime time;
  final String title;
  final bool isCompleted;
  final TimelineType type;
  final String? id;
  final String? habitType;

  TimelineItem({
    required this.time,
    required this.title,
    required this.isCompleted,
    required this.type,
    this.id,
    this.habitType,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isLoading = true;
  bool hasNotificationPermission = true;
  String userName = 'User';
  List<TimelineItem> timelineItems = [];
  Timer? _clockTimer;
  DateTime? _loadedDay;
  StreamSubscription? _notificationSub;
  StreamSubscription? _dataChangedSub;

  @override
  void initState() {
    super.initState();

    onHomeScreenRefresh = _loadData;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
      final ns = notification_service.NotificationService();
      _notificationSub = ns.notificationResponseStream.listen((_) {
        if (mounted) _loadData();
      });
      _dataChangedSub = ns.dataChangedStream.listen((_) {
        if (mounted) _loadData();
      });

      _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          if (_loadedDay == null ||
              today.year != _loadedDay!.year ||
              today.month != _loadedDay!.month ||
              today.day != _loadedDay!.day) {
            _loadData();
          } else {
            _refreshNowOnly();
          }
        }
      });
    });
  }

  @override
  void dispose() {
    onHomeScreenRefresh = null;
    _clockTimer?.cancel();
    _notificationSub?.cancel();
    _dataChangedSub?.cancel();
    super.dispose();
  }

  void _refreshNowOnly() {
    final now = DateTime.now();
    setState(() {
      // Remove old NOW indicator
      timelineItems.removeWhere((e) => e.type == TimelineType.now);

      timelineItems.add(
        TimelineItem(
          time: now,
          title: 'NOW',
          isCompleted: false,
          type: TimelineType.now,
        ),
      );
      // Sort timeline
      timelineItems.sort((a, b) => a.time.compareTo(b.time));
    });
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
      // Load user name
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        userName = prefs.getString('userName') ?? 'User';
      });

      // Check notification permission
      final notificationService = notification_service.NotificationService();
      hasNotificationPermission = await notificationService.hasPermission();

      final storage = StorageService();

      // Load data
      final List<Reminder> reminders = await storage.getReminders();
      final List<Habit> habits = await storage.getHabits();

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      _loadedDay = today;
      final items = <TimelineItem>[];

      // Habits
      for (final h in habits.where((h) => h.isActive)) {
        final habitTime = DateTime(
          today.year,
          today.month,
          today.day,
          h.targetTime.hour,
          h.targetTime.minute,
        );
        items.add(
          TimelineItem(
            time: habitTime,
            title: h.title,
            isCompleted: h.isCompletedToday(),
            type: TimelineType.habit,
            id: h.id,
            habitType: h.type.toString().split('.').last, // Store habit type
          ),
        );
      }

      // Reminders
      for (final r in reminders) {
        if (_isSameDay(r.dateTime, today)) {
          items.add(
            TimelineItem(
              time: r.dateTime,
              title: r.displayTitle,
              isCompleted: r.isCompleted,
              type: TimelineType.reminder,
              id: r.id,
            ),
          );
        }
      }

      // NOW indicator
      items.add(
        TimelineItem(
          time: now,
          title: 'NOW',
          isCompleted: false,
          type: TimelineType.now,
        ),
      );

      items.sort((a, b) => a.time.compareTo(b.time));

      setState(() {
        timelineItems = items;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading data: $e');
      setState(() {
        isLoading = false;
      });
      // Optionally show an error message to the user
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Error loading data')));
      }
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _motivationalLine() {
    final completed = timelineItems.where((e) => e.isCompleted).length;
    if (completed == 0) return 'Let’s build some momentum ✨';
    if (completed < 3) return 'Nice start, keep going 💪';
    return 'You’re on a roll today 🔥';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : !hasNotificationPermission
          ? _buildPermissionWarning()
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await _loadData();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 60, 16, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 6),
                    Text(
                      _motivationalLine(),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 28),
                    _buildTimeline(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getGreeting(),
                style: AppTextStyles.bodyLarge.copyWith(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(userName, style: AppTextStyles.headerLarge),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(Icons.settings_outlined, color: AppColors.primary),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsScreen(
                    onNameChanged: (newName) {
                      setState(() {
                        userName = newName;
                      });
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTimeline() {
    return Column(children: timelineItems.map(_buildTimelineItem).toList());
  }

  Widget _buildTimelineItem(TimelineItem item) {
    if (item.type == TimelineType.now) {
      return _nowIndicator(item.time);
    }

    final color = item.type == TimelineType.habit
        ? AppColors.accent
        : AppColors.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // DOT + LINE
        Column(
          children: [
            GestureDetector(
              onTap: () => _toggleComplete(item),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: item.isCompleted ? color : Colors.transparent,
                  border: Border.all(color: color, width: 2),
                  shape: BoxShape.circle,
                ),
                child: item.isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
            ),
            Container(width: 2, height: 70, color: Colors.grey[300]),
          ],
        ),
        const SizedBox(width: 16),

        // CARD
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _formatTime(item.time),
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _buildInlineChips(item),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (item.type == TimelineType.reminder)
                  FutureBuilder<Widget>(
                    future: _buildReminderTitleRow(item),
                    builder: (context, snapshot) {
                      return snapshot.data ??
                          Text(
                            item.title,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration: item.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          );
                    },
                  )
                else
                  Text(
                    item.title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration:
                          item.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<Widget> _buildReminderTitleRow(TimelineItem item) async {
    final storageService = StorageService();
    final reminders = await storageService.getReminders();
    final reminder = reminders.firstWhere(
      (r) => r.id == item.id,
      orElse: () => Reminder(
        id: '',
        title: item.title,
        dateTime: item.time,
        priority: ReminderPriority.normal,
        category: ReminderCategory.personal,
      ),
    );

    final priorityColor = _getPriorityColor(reminder.priority);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            item.title,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              decoration: item.isCompleted ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
        const SizedBox(width: 10),
        _statusChip(
          text: _formatPriority(reminder.priority).toUpperCase(),
          color: priorityColor,
          icon: _getPriorityIcon(reminder.priority),
        ),
      ],
    );
  }

  Widget _buildInlineChips(TimelineItem item) {
    if (item.type == TimelineType.reminder) {
      return FutureBuilder<List<Widget>>(
        future: _buildReminderChips(item),
        builder: (context, snapshot) {
          final chips = snapshot.data ?? const <Widget>[];
          if (chips.isEmpty) return const SizedBox.shrink();
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: _withChipSpacing(chips),
            ),
          );
        },
      );
    }

    final chips = _buildHabitChips(item);
    if (chips.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(mainAxisSize: MainAxisSize.min, children: _withChipSpacing(chips)),
    );
  }

  List<Widget> _withChipSpacing(List<Widget> chips) {
    final out = <Widget>[];
    for (var i = 0; i < chips.length; i++) {
      if (i != 0) out.add(const SizedBox(width: 8));
      out.add(chips[i]);
    }
    return out;
  }

  Future<List<Widget>> _buildReminderChips(TimelineItem item) async {
    final storageService = StorageService();
    final reminders = await storageService.getReminders();
    final reminder = reminders.firstWhere(
      (r) => r.id == item.id,
      orElse: () => Reminder(
        id: '',
        title: '',
        dateTime: DateTime.now(),
        priority: ReminderPriority.normal,
        category: ReminderCategory.personal,
      ),
    );

    final chips = <Widget>[];

    final snoozedUntilRaw = reminder.meta['snoozedUntil'];
    final snoozedUntil = snoozedUntilRaw is String
        ? DateTime.tryParse(snoozedUntilRaw)
        : null;
    final isSnoozed =
        !reminder.isCompleted &&
        snoozedUntil != null &&
        snoozedUntil.isAfter(DateTime.now());
    final isMissed =
        !reminder.isCompleted && reminder.dateTime.isBefore(DateTime.now());

    if (isMissed) {
      chips.add(_statusChip(text: 'MISSED', color: Colors.redAccent));
    }
    if (isSnoozed) {
      chips.add(
        _statusChip(
          text: 'SNOOZED ${_formatTime(snoozedUntil)}',
          color: Colors.orange,
          icon: Icons.snooze_rounded,
        ),
      );
    }

    if (reminder.type != ReminderType.general) {
      chips.add(
        _statusChip(
          text: reminder.type.name
              .replaceAllMapped(
                RegExp(r'([a-z])([A-Z])'),
                (m) => '${m[1]} ${m[2]}',
              )
              .toUpperCase(),
          color: AppColors.accent,
        ),
      );
    }

    chips.add(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          _formatCategory(reminder.category).toUpperCase(),
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    return chips;
  }

  List<Widget> _buildHabitChips(TimelineItem item) {
    final habitType = item.habitType ?? 'Habit';

    return [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.repeat, size: 14, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(
              habitType,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _statusChip({
    required String text,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: AppTextStyles.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(ReminderPriority priority) {
    switch (priority) {
      case ReminderPriority.urgent:
        return Colors.red;
      case ReminderPriority.important:
        return Colors.orange;
      case ReminderPriority.normal:
        return Colors.blue;
    }
  }

  IconData _getPriorityIcon(ReminderPriority priority) {
    switch (priority) {
      case ReminderPriority.urgent:
        return Icons.error_outline;
      case ReminderPriority.important:
        return Icons.warning_amber_rounded;
      case ReminderPriority.normal:
        return Icons.info_outline;
    }
  }

  String _formatPriority(ReminderPriority priority) {
    return priority.toString().split('.').last;
  }

  // Remove unused _buildDivider method

  String _formatCategory(ReminderCategory category) {
    return category.toString().split('.').last;
  }

  Future<void> _toggleComplete(TimelineItem item) async {
    final storageService = StorageService();

    if (item.type == TimelineType.reminder) {
      final reminders = await storageService.getReminders();
      final reminder = reminders.firstWhere((r) => r.id == item.id);
      final updatedReminder = reminder.copyWith(
        isCompleted: !item.isCompleted,
        completedAt: item.isCompleted ? null : DateTime.now(),
      );
      await storageService.updateReminder(updatedReminder);
    } else if (item.type == TimelineType.habit) {
      final habits = await storageService.getHabits();
      final habit = habits.firstWhere((h) => h.id == item.id);

      // Update completed dates for habit
      final today = DateTime.now();
      final completedDates = List<DateTime>.from(habit.completedDates);

      if (item.isCompleted) {
        // Remove today from completed dates
        completedDates.removeWhere((date) => _isSameDay(date, today));
      } else {
        // Add today to completed dates if not already present
        if (!completedDates.any((date) => _isSameDay(date, today))) {
          completedDates.add(today);
        }
      }

      final updatedHabit = habit.copyWith(
        completedDates: completedDates,
        streak: habit.computeCurrentStreak(completedDates),
        updatedAt: DateTime.now(),
      );
      await storageService.updateHabit(updatedHabit);
    }
    _loadData();
  }

  Widget _nowIndicator(DateTime time) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              children: [
                Text(
                  'NOW',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Container(height: 2, color: Colors.red)),
                const SizedBox(width: 8),
                Text(
                  _formatTime(time),
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour > 12 ? time.hour - 12 : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '${hour == 0 ? 12 : hour}:$minute $period';
  }

  Widget _buildPermissionWarning() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_off_rounded,
              size: 64,
              color: AppColors.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 20),
            Text(
              'Notifications Disabled',
              style: AppTextStyles.headerSmall.copyWith(
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Please enable notifications to receive reminders',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                final notificationService =
                    notification_service.NotificationService();
                await notificationService.requestPermission();
                setState(() {});
                await _loadData();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Enable Notifications'),
            ),
          ],
        ),
      ),
    );
  }
}
