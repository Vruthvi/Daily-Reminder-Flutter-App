import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../models/habit_model.dart';
import '../services/storage_service.dart';

class AddHabitScreen extends StatefulWidget {
  final Habit? habit;

  const AddHabitScreen({super.key, this.habit});

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customTypeController = TextEditingController();

  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  HabitType _selectedType = HabitType.custom;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.habit != null) {
      _selectedTime = widget.habit!.targetTime;
      _selectedType = widget.habit!.type;
      if (_selectedType == HabitType.custom) {
        _customTypeController.text =
            (widget.habit!.customType?.trim().isNotEmpty == true)
            ? widget.habit!.customType!
            : widget.habit!.title;
      }
    } else {
      _selectedType = HabitType.wakeUp;
    }
  }

  @override
  void dispose() {
    _customTypeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.background,
        foregroundColor: Colors.black87,
        title: Text(
          widget.habit == null ? 'Add Habit' : 'Edit Habit',
          style: AppTextStyles.headerMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (widget.habit != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _deleteHabit,
              tooltip: 'Delete Habit',
              iconSize: 26,
            ),
          IconButton(
            onPressed: _saveHabit,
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

      // ================= BODY =================
      body: Form(
        key: _formKey,
        onChanged: () => setState(() {}),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_selectedType == HabitType.custom) ...[
                _sectionCard(
                  child: _inputField(
                    controller: _customTypeController,
                    label: 'Habit Name',
                    validator: (value) {
                      if (_selectedType == HabitType.custom &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Please enter a habit name';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ] else ...[
                _sectionCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      _getHabitTypeDisplayName(_selectedType),
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'This habit uses the selected type as the title.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              _sectionTitle('Habit Type'),
              _choiceWrap<HabitType>(
                values: HabitType.values,
                selected: _selectedType,
                onSelected: (v) {
                  setState(() {
                    _selectedType = v;
                    if (v != HabitType.custom) {
                      _customTypeController.clear();
                    }
                  });
                },
                labelBuilder: _getHabitTypeDisplayName,
              ),

              const SizedBox(height: 24),

              _sectionTitle('Target Time'),
              _sectionCard(
                child: ListTile(
                  onTap: _pickTime,
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.access_time_rounded,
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
                    _formatTime(_selectedTime),
                    style: AppTextStyles.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteHabit() async {
    if (widget.habit == null) return;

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
              Text('Delete Habit'),
            ],
          ),
          content: Text(
            'Are you sure you want to delete "${widget.habit!.title}"?',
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

    if (confirm == true) {
      final storageService = StorageService();
      await storageService.deleteHabit(widget.habit!.id);

      if (mounted) Navigator.pop(context, true);
    }
  }

  // ================= UI HELPERS =================

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
    ),
  );

  Widget _sectionCard({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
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

  Widget _choiceWrap<T>({
    required List<T> values,
    required T selected,
    required Function(T) onSelected,
    required String Function(T) labelBuilder,
  }) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: values.map((value) {
      final isSelected = selected == value;
      return GestureDetector(
        onTap: () => onSelected(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            labelBuilder(value),
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      );
    }).toList(),
  );

  String _getHabitTypeDisplayName(HabitType type) {
    switch (type) {
      case HabitType.wakeUp:
        return 'Wake Up';
      case HabitType.exercise:
        return 'Exercise';
      case HabitType.study:
        return 'Study';
      case HabitType.drinkWater:
        return 'Drink Water';
      case HabitType.medication:
        return 'Medication';
      case HabitType.custom:
        return 'Custom';
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (time != null) setState(() => _selectedTime = time);
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void _saveHabit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final title = _selectedType == HabitType.custom
        ? _customTypeController.text.trim()
        : _getHabitTypeDisplayName(_selectedType);

    final habit = Habit(
      id: widget.habit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: title.isEmpty ? 'Habit' : title,
      type: _selectedType,
      customType: _selectedType == HabitType.custom
          ? _customTypeController.text.trim()
          : null,
      targetTime: _selectedTime,
      streak: widget.habit?.streak ?? 0,
      completedDates: widget.habit?.completedDates ?? [],
      isActive: widget.habit?.isActive ?? true,
      createdAt: widget.habit?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final storageService = StorageService();
    if (widget.habit == null) {
      await storageService.addHabit(habit);
    } else {
      await storageService.updateHabit(habit);
    }

    if (mounted) Navigator.pop(context, true);
  }
}
