import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../models/reminder_model.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart' as notification_service;

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }
}

class AddReminderScreen extends StatefulWidget {
  final Reminder? reminder;

  const AddReminderScreen({super.key, this.reminder});

  @override
  State<AddReminderScreen> createState() => _AddReminderScreenState();
}

class _AddReminderScreenState extends State<AddReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _metaLine1Controller = TextEditingController();
  final _metaLine2Controller = TextEditingController();

  DateTime _selectedDateTime = DateTime.now();
  ReminderPriority _selectedPriority = ReminderPriority.normal;
  ReminderCategory _selectedCategory = ReminderCategory.personal;
  ReminderType _selectedType = ReminderType.general;
  RepeatOption _selectedRepeat = RepeatOption.none;

  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    if (widget.reminder != null) {
      _titleController.text = widget.reminder!.title;
      _descriptionController.text = widget.reminder!.description ?? '';
      _selectedDateTime = widget.reminder!.dateTime;
      _selectedPriority = widget.reminder!.priority;
      _selectedCategory = widget.reminder!.category;
      _selectedType = widget.reminder!.type;
      _selectedRepeat = widget.reminder!.repeatOption;
      _metaLine1Controller.text = (widget.reminder!.meta['line1'] ?? '')
          .toString();
      _metaLine2Controller.text = (widget.reminder!.meta['line2'] ?? '')
          .toString();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _metaLine1Controller.dispose();
    _metaLine2Controller.dispose();
    super.dispose();
  }

  // ================= DELETE REMINDER =================
  Future<void> _deleteReminder() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: const [
              Icon(Icons.delete_rounded, color: Colors.redAccent, size: 28),
              SizedBox(width: 12),
              Text('Delete Reminder'),
            ],
          ),
          content: Text(
            'Are you sure you want to delete "${widget.reminder?.title}"?',
            style: AppTextStyles.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );

    if (confirm == true && widget.reminder != null) {
      await notification_service.NotificationService()
          .cancelReminderNotificationChain(reminderId: widget.reminder!.id);
      await _storageService.deleteReminder(widget.reminder!.id);
      if (mounted) Navigator.pop(context, true);
    }
  }

  // ================= SAVE REMINDER =================
  void _saveReminder() async {
    if (_formKey.currentState!.validate()) {
      final autoTitle = _buildAutoTitle();
      final titleText = _titleController.text.trim().isEmpty
          ? autoTitle
          : _titleController.text.trim();
      final meta = <String, dynamic>{
        if (_selectedType != ReminderType.general)
          'line1': _metaLine1Controller.text.trim(),
        if (_selectedType != ReminderType.general)
          'line2': _metaLine2Controller.text.trim(),
      };

      // Preserve snooze info when editing unless time/type changes.
      if (widget.reminder != null) {
        final existing = widget.reminder!;
        final keepSnooze =
            existing.dateTime == _selectedDateTime &&
            existing.type == _selectedType &&
            existing.meta['line1'] == meta['line1'] &&
            existing.meta['line2'] == meta['line2'];
        if (keepSnooze && existing.meta['snoozedUntil'] != null) {
          meta['snoozedUntil'] = existing.meta['snoozedUntil'];
          if (existing.meta['snoozeMinutes'] != null) {
            meta['snoozeMinutes'] = existing.meta['snoozeMinutes'];
          }
        }
      }
      final reminder = Reminder(
        id:
            widget.reminder?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: titleText.isEmpty ? 'Reminder' : titleText,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dateTime: _selectedDateTime,
        priority: _selectedPriority,
        category: _selectedCategory,
        type: _selectedType,
        meta: meta,
        repeatOption: _selectedRepeat,
        createdAt: widget.reminder?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (widget.reminder == null) {
        await _storageService.addReminder(reminder);
      } else {
        await _storageService.updateReminder(reminder);
      }

      if (mounted) Navigator.pop(context, true);
    }
  }

  String _buildAutoTitle() {
    if (_selectedType == ReminderType.general) return 'Reminder';
    final line1 = _metaLine1Controller.text.trim();
    final typeLabel = _selectedType.name
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .toUpperCase();
    if (line1.isEmpty) return typeLabel;
    return '$typeLabel: $line1';
  }

  // ================= PICK DATE/TIME =================
  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    if (!mounted) return;
    if (date != null) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
      );
      if (!mounted) return;
      if (time != null) {
        setState(() {
          _selectedDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.reminder != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.background,
        foregroundColor: Colors.black87,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Text(
          isEditing ? 'Edit Reminder' : 'Add Reminder',
          style: AppTextStyles.headerMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _deleteReminder,
              tooltip: 'Delete Reminder',
              iconSize: 26,
            ),
          IconButton(
            onPressed: _saveReminder,
            icon: Container(
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(1),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            tooltip: 'Save Reminder',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionCard(
                child: Column(
                  children: [
                    _inputField(
                      controller: _titleController,
                      label: 'Title',
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a title';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _inputField(
                      controller: _descriptionController,
                      label: 'Description (optional)',
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle('Target Time'),
              _sectionCard(
                child: ListTile(
                  onTap: _pickDateTime,
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.calendar_today_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    'Reminder Time',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${_selectedDateTime.day}/${_selectedDateTime.month}/${_selectedDateTime.year} '
                    '${_selectedDateTime.hour.toString().padLeft(2, '0')}:${_selectedDateTime.minute.toString().padLeft(2, '0')}',
                    style: AppTextStyles.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
              const SizedBox(height: 24),
              _sectionTitle('Priority'),
              _prioritySelector(),
              const SizedBox(height: 24),
              _sectionTitle('Category'),
              _categorySelector(),
              const SizedBox(height: 24),
              _sectionTitle('Type'),
              _typeSelector(),
              if (_selectedType != ReminderType.general) ...[
                const SizedBox(height: 14),
                _sectionCard(child: _buildSpecialFields()),
              ],
              const SizedBox(height: 24),
              _sectionTitle('Repeat'),
              _repeatSelector(),
            ],
          ),
        ),
      ),
    );
  }

  // ================= UI HELPERS =================
  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: AppTextStyles.bodyMedium,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  // ================= NEW SELECTORS =================
  Widget _prioritySelector() {
    return _sectionCard(
      child: Column(
        children: ReminderPriority.values.map((priority) {
          final isSelected = _selectedPriority == priority;
          return _selectorItem(
            title: _formatPriority(priority),
            subtitle: _getPriorityDescription(priority),
            icon: _getPriorityIcon(priority),
            color: _getPriorityColor(priority),
            isSelected: isSelected,
            onTap: () => setState(() => _selectedPriority = priority),
          );
        }).toList(),
      ),
    );
  }

  Widget _categorySelector() {
    return _sectionCard(
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.5,
        children: ReminderCategory.values.map((category) {
          final isSelected = _selectedCategory == category;
          return _categoryCard(
            title: _formatCategory(category),
            icon: _getCategoryIcon(category),
            color: _getCategoryColor(category),
            isSelected: isSelected,
            onTap: () => setState(() => _selectedCategory = category),
          );
        }).toList(),
      ),
    );
  }

  Widget _typeSelector() {
    return _sectionCard(
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.5,
        children: ReminderType.values.map((type) {
          final isSelected = _selectedType == type;
          return _typeCard(
            title: _formatType(type),
            icon: _getTypeIcon(type),
            isSelected: isSelected,
            onTap: () => setState(() => _selectedType = type),
          );
        }).toList(),
      ),
    );
  }

  Widget _repeatSelector() {
    return _sectionCard(
      child: Column(
        children: RepeatOption.values.map((repeat) {
          final isSelected = _selectedRepeat == repeat;
          return _selectorItem(
            title: _formatRepeat(repeat),
            subtitle: _getRepeatDescription(repeat),
            icon: _getRepeatIcon(repeat),
            color: AppColors.primary,
            isSelected: isSelected,
            onTap: () => setState(() => _selectedRepeat = repeat),
          );
        }).toList(),
      ),
    );
  }

  // ================= SELECTOR COMPONENTS =================
  Widget _selectorItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.1)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected ? color : color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: isSelected ? Colors.white : color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isSelected ? color : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected) Icon(Icons.check_circle, color: color, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryCard({
    required String title,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isSelected ? color : color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : color,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? color : AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isSelected) Icon(Icons.check_circle, color: color, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _typeCard({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: AppColors.primary, size: 16),
          ],
        ),
      ),
    );
  }

  // ================= HELPER METHODS =================
  String _formatPriority(ReminderPriority priority) {
    switch (priority) {
      case ReminderPriority.urgent:
        return 'Urgent';
      case ReminderPriority.important:
        return 'Important';
      case ReminderPriority.normal:
        return 'Normal';
    }
  }

  String _getPriorityDescription(ReminderPriority priority) {
    switch (priority) {
      case ReminderPriority.urgent:
        return 'High priority with repeat alerts';
      case ReminderPriority.important:
        return 'Above normal priority';
      case ReminderPriority.normal:
        return 'Standard priority';
    }
  }

  IconData _getPriorityIcon(ReminderPriority priority) {
    switch (priority) {
      case ReminderPriority.urgent:
        return Icons.priority_high_rounded;
      case ReminderPriority.important:
        return Icons.notifications_active_rounded;
      case ReminderPriority.normal:
        return Icons.notifications_rounded;
    }
  }

  Color _getPriorityColor(ReminderPriority priority) {
    switch (priority) {
      case ReminderPriority.urgent:
        return AppColors.error;
      case ReminderPriority.important:
        return AppColors.warning;
      case ReminderPriority.normal:
        return AppColors.primary;
    }
  }

  String _formatCategory(ReminderCategory category) {
    return category.name
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .capitalize();
  }

  IconData _getCategoryIcon(ReminderCategory category) {
    switch (category) {
      case ReminderCategory.personal:
        return Icons.person_rounded;
      case ReminderCategory.work:
        return Icons.work_rounded;
      case ReminderCategory.health:
        return Icons.favorite_rounded;
      case ReminderCategory.bills:
        return Icons.receipt_long_rounded;
      case ReminderCategory.study:
        return Icons.school_rounded;
      case ReminderCategory.family:
        return Icons.groups_rounded;
    }
  }

  Color _getCategoryColor(ReminderCategory category) {
    switch (category) {
      case ReminderCategory.personal:
        return AppColors.info;
      case ReminderCategory.work:
        return AppColors.primary;
      case ReminderCategory.health:
        return AppColors.error;
      case ReminderCategory.bills:
        return AppColors.success;
      case ReminderCategory.study:
        return AppColors.warning;
      case ReminderCategory.family:
        return AppColors.accent;
    }
  }

  String _formatType(ReminderType type) {
    return type.name
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .capitalize();
  }

  IconData _getTypeIcon(ReminderType type) {
    switch (type) {
      case ReminderType.general:
        return Icons.notifications_rounded;
      case ReminderType.medicine:
        return Icons.medication_rounded;
      case ReminderType.billPayment:
        return Icons.receipt_long_rounded;
      case ReminderType.exam:
        return Icons.quiz_rounded;
      case ReminderType.assignment:
        return Icons.assignment_rounded;
      case ReminderType.meeting:
        return Icons.groups_rounded;
      case ReminderType.birthday:
        return Icons.cake_rounded;
      case ReminderType.anniversary:
        return Icons.celebration_rounded;
      case ReminderType.travel:
        return Icons.luggage_rounded;
    }
  }

  String _formatRepeat(RepeatOption repeat) {
    switch (repeat) {
      case RepeatOption.none:
        return 'No Repeat';
      case RepeatOption.daily:
        return 'Daily';
      case RepeatOption.weekly:
        return 'Weekly';
      case RepeatOption.monthly:
        return 'Monthly';
    }
  }

  String _getRepeatDescription(RepeatOption repeat) {
    switch (repeat) {
      case RepeatOption.none:
        return 'One-time reminder';
      case RepeatOption.daily:
        return 'Repeats every day';
      case RepeatOption.weekly:
        return 'Repeats every week';
      case RepeatOption.monthly:
        return 'Repeats every month';
    }
  }

  IconData _getRepeatIcon(RepeatOption repeat) {
    switch (repeat) {
      case RepeatOption.none:
        return Icons.event_rounded;
      case RepeatOption.daily:
        return Icons.today_rounded;
      case RepeatOption.weekly:
        return Icons.date_range_rounded;
      case RepeatOption.monthly:
        return Icons.calendar_month_rounded;
    }
  }

  Widget _buildSpecialFields() {
    final (label1, hint1, label2, hint2) = _specialFieldLabels(_selectedType);

    return Column(
      children: [
        _inputField(
          controller: _metaLine1Controller,
          label: label1,
          validator: (v) {
            if (_selectedType == ReminderType.general) return null;
            if (v == null || v.trim().isEmpty) return 'Required';
            return null;
          },
        ),
        const SizedBox(height: 14),
        _inputField(
          controller: _metaLine2Controller,
          label: label2,
          validator: (v) => null,
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            hint1.isEmpty ? hint2 : '$hint1${hint2.isEmpty ? '' : ' • $hint2'}',
            style: AppTextStyles.caption.copyWith(color: Colors.grey[600]),
          ),
        ),
      ],
    );
  }

  (String, String, String, String) _specialFieldLabels(ReminderType type) {
    switch (type) {
      case ReminderType.medicine:
        return (
          'Medicine name',
          'Example: Vitamin D',
          'Dosage / notes',
          'Example: 1 tablet after lunch',
        );
      case ReminderType.billPayment:
        return (
          'Bill name',
          'Example: Electricity',
          'Amount / due info',
          'Example: 45 due on 10th',
        );
      case ReminderType.exam:
        return (
          'Subject / exam',
          'Example: Math final',
          'Location / notes',
          'Example: Room 204',
        );
      case ReminderType.assignment:
        return (
          'Assignment',
          'Example: Project report',
          'Course / notes',
          'Example: CS101',
        );
      case ReminderType.meeting:
        return (
          'Meeting title',
          'Example: Team sync',
          'Location / link',
          'Example: Zoom / Office',
        );
      case ReminderType.birthday:
        return ('Person', 'Example: Mom', 'Gift / notes', 'Optional');
      case ReminderType.anniversary:
        return (
          'Occasion',
          'Example: Wedding anniversary',
          'Notes',
          'Optional',
        );
      case ReminderType.travel:
        return (
          'Destination',
          'Example: Airport',
          'Packing / notes',
          'Optional',
        );
      case ReminderType.general:
        return ('', '', '', '');
    }
  }
}
