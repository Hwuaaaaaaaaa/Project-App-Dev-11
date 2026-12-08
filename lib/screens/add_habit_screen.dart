import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../repositories/habit_repository.dart';
import '../utils/app_colors.dart';

class AddHabitScreen extends StatefulWidget {
  const AddHabitScreen({super.key, required this.userId, this.habit});

  final int userId;
  final Habit? habit;

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  static const _categories = [
    'Health',
    'Fitness',
    'Productivity',
    'Education',
    'Personal',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  late final HabitRepository _repository;
  late String _category;
  late int _color;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    _repository = HabitRepository(userId: widget.userId);
    final habit = widget.habit;
    _nameController.text = habit?.name ?? '';
    _descriptionController.text = habit?.description ?? '';
    _category = habit?.category ?? _categories.first;
    _color = habit?.color ?? AppColors.habitColors.first.toARGB32();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final previous = widget.habit;
    final habit = Habit(
      id: previous?.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      color: _color,
      createdAt: previous?.createdAt ?? DateTime.now().toIso8601String(),
      isArchived: previous?.isArchived ?? false,
      userId: widget.userId,
    );

    try {
      if (_editing) {
        await _repository.update(habit);
      } else {
        await _repository.insert(habit);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Could not save this habit: $error';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_editing ? 'Edit habit' : 'New habit')),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              _editing
                  ? 'Keep your routine relevant.'
                  : 'Make it easy to start.',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Habit name',
                hintText: 'e.g. Read for 15 minutes',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Please enter a habit name'
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 140,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Add a little detail',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.grid_view_rounded),
              ),
              items: _categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Choose a color',
              style: TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children: AppColors.habitColors.map((color) {
                final value = color.toARGB32();
                return InkWell(
                  onTap: () => setState(() => _color = value),
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == value
                            ? AppColors.ink
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: _color == value
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 30),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_editing ? 'Save changes' : 'Create habit'),
            ),
          ],
        ),
      ),
    ),
  );
}
