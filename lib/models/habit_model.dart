import 'package:flutter/material.dart';

enum HabitType { wakeUp, exercise, study, drinkWater, medication, custom }

class Habit {
  String id;
  String title;
  HabitType type;
  String? customType;
  TimeOfDay targetTime;
  int streak;
  List<DateTime> completedDates;
  bool isActive;
  DateTime? createdAt;
  DateTime? updatedAt;

  Habit({
    required this.id,
    required this.title,
    required this.type,
    this.customType,
    required this.targetTime,
    this.streak = 0,
    this.completedDates = const [],
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type.name,
      'customType': customType,
      'targetTime':
          '${targetTime.hour.toString().padLeft(2, '0')}:${targetTime.minute.toString().padLeft(2, '0')}',
      'streak': streak,
      'completedDates': completedDates
          .map((date) => date.toIso8601String())
          .toList(),
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    final timeParts = (json['targetTime'] as String).split(':');
    return Habit(
      id: json['id'],
      title: json['title'],
      type: HabitType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => HabitType.custom,
      ),
      customType: json['customType'],
      targetTime: TimeOfDay(
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      ),
      streak: json['streak'] ?? 0,
      completedDates: (json['completedDates'] as List<dynamic>)
          .map((date) => DateTime.parse(date))
          .toList(),
      isActive: json['isActive'] ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }

  Habit copyWith({
    String? id,
    String? title,
    HabitType? type,
    String? customType,
    TimeOfDay? targetTime,
    int? streak,
    List<DateTime>? completedDates,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      customType: customType ?? this.customType,
      targetTime: targetTime ?? this.targetTime,
      streak: streak ?? this.streak,
      completedDates: completedDates ?? this.completedDates,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool isCompletedToday() {
    final today = DateTime.now();
    return completedDates.any(
      (date) =>
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day,
    );
  }

  void markCompletedToday() {
    final today = DateTime.now();
    if (!isCompletedToday()) {
      completedDates.add(today);
      streak = computeCurrentStreak(completedDates);
    }
  }

  int computeCurrentStreak(List<DateTime> dates) {
    bool isSameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;

    final uniqueDays = dates
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    if (uniqueDays.isEmpty) return 0;

    var streakCount = 0;
    var cursor = DateTime.now();
    cursor = DateTime(cursor.year, cursor.month, cursor.day);

    for (;;) {
      final has = uniqueDays.any((d) => isSameDay(d, cursor));
      if (!has) break;
      streakCount++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return streakCount;
  }

  int getWeeklyStreak() {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 6));

    return completedDates
        .where(
          (date) =>
              date.isAfter(weekStart.subtract(const Duration(days: 1))) &&
              date.isBefore(weekEnd.add(const Duration(days: 1))),
        )
        .length;
  }

  int getMonthlyStreak() {
    final now = DateTime.now();
    return completedDates
        .where((date) => date.year == now.year && date.month == now.month)
        .length;
  }
}
