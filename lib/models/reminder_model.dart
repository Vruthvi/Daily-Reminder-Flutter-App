enum ReminderPriority { normal, important, urgent }

enum ReminderCategory { personal, study, work, health, bills, family }

enum ReminderType {
  general,
  medicine,
  billPayment,
  exam,
  assignment,
  meeting,
  birthday,
  anniversary,
  travel,
}

enum RepeatOption { none, daily, weekly, monthly }

class Reminder {
  String id;
  String title;
  String? description;
  DateTime dateTime;
  RepeatOption repeatOption;
  ReminderPriority priority;
  ReminderCategory category;
  ReminderType type;
  Map<String, dynamic> meta;
  bool isCompleted;
  DateTime? completedAt;
  bool isNotified;
  DateTime? createdAt;
  DateTime? updatedAt;

  Reminder({
    required this.id,
    required this.title,
    this.description,
    required this.dateTime,
    this.repeatOption = RepeatOption.none,
    this.priority = ReminderPriority.normal,
    this.category = ReminderCategory.personal,
    this.type = ReminderType.general,
    this.meta = const {},
    this.isCompleted = false,
    this.completedAt,
    this.isNotified = false,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dateTime': dateTime.toIso8601String(),
      'repeatOption': repeatOption.name,
      'priority': priority.name,
      'category': category.name,
      'type': type.name,
      'meta': meta,
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
      'isNotified': isNotified,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      dateTime: DateTime.parse(json['dateTime']),
      repeatOption: RepeatOption.values.firstWhere(
        (e) => e.name == json['repeatOption'],
        orElse: () => RepeatOption.none,
      ),
      priority: ReminderPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => ReminderPriority.normal,
      ),
      category: ReminderCategory.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => ReminderCategory.personal,
      ),
      type: ReminderType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ReminderType.general,
      ),
      meta: (json['meta'] as Map?)?.cast<String, dynamic>() ?? const {},
      isCompleted: json['isCompleted'] ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      isNotified: json['isNotified'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }

  Reminder copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dateTime,
    RepeatOption? repeatOption,
    ReminderPriority? priority,
    ReminderCategory? category,
    ReminderType? type,
    Map<String, dynamic>? meta,
    bool? isCompleted,
    DateTime? completedAt,
    bool? isNotified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      repeatOption: repeatOption ?? this.repeatOption,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      type: type ?? this.type,
      meta: meta ?? this.meta,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      isNotified: isNotified ?? this.isNotified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get displayTitle {
    if (type == ReminderType.general) return title;
    final line1 = (meta['line1'] ?? '').toString().trim();
    if (line1.isEmpty) return title;
    final typeLabel = type.name.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (m) => '${m[1]} ${m[2]}',
    );
    final prettyType = typeLabel.isEmpty
        ? 'Reminder'
        : '${typeLabel[0].toUpperCase()}${typeLabel.substring(1)}';
    return '$prettyType: $line1';
  }

  String? get displaySubtitle {
    final parts = <String>[];
    final line2 = (meta['line2'] ?? '').toString().trim();
    if (line2.isNotEmpty) parts.add(line2);
    if (description != null && description!.trim().isNotEmpty) {
      parts.add(description!.trim());
    }
    if (parts.isEmpty) return null;
    return parts.join(' • ');
  }
}
