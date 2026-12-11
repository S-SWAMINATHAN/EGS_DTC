import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_categories.dart';
import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../core/responsive.dart';
import '../models/entry.dart';
import '../providers/entry_provider.dart';

class EntryFormScreen extends StatefulWidget {
  final Entry? entry;
  final String initialType;
  const EntryFormScreen({super.key, this.entry, this.initialType = 'Home'});

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  String? _category;
  late String _type;
  late DateTime _date;

  bool get _isEdit => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(
      text: e == null ? '' : e.amount.toStringAsFixed(2),
    );
    _category = e?.category;
    _type = e?.type ?? widget.initialType;
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<EntryProvider>();
    final entry = Entry(
      id: widget.entry?.id,
      title: _title.text.trim(),
      amount: double.parse(_amount.text.trim()),
      category: _category!,
      type: _type,
      date: _date,
      owner: widget.entry?.owner ?? '',
    );
    if (_isEdit) {
      await provider.updateEntry(entry);
    } else {
      await provider.add(entry);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  Widget _typePill(String t, IconData icon) {
    final sel = _type == t;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: sel ? context.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: sel ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(t,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: sel ? Colors.white : AppColors.textSecondary,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit expense' : 'New expense')),
      body: ResponsiveBody(
        maxWidth: 600,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            children: [
              // Big amount
              Container(
                padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.lg, horizontal: AppSpacing.md),
                decoration: BoxDecoration(
                  gradient: AppColors.heroOf(context),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Text('Amount',
                        style: AppTextStyles.subtitle
                            .copyWith(color: Colors.white70)),
                    TextFormField(
                      controller: _amount,
                      textAlign: TextAlign.center,
                      textInputAction: TextInputAction.next,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,2}')),
                      ],
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                      cursorColor: Colors.white,
                      decoration: InputDecoration(
                        hintText: '0.00',
                        hintStyle: const TextStyle(color: Colors.white38),
                        prefixText: '₹ ',
                        prefixStyle: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        errorStyle: const TextStyle(color: Colors.white),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Amount is required';
                        }
                        final n = double.tryParse(v.trim());
                        if (n == null) return 'Enter a valid number';
                        if (n <= 0) return 'Amount must be greater than 0';
                        if (n > 10000000) return 'Amount is too large';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Type
              const Text('Type', style: AppTextStyles.subtitle),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                child: Row(
                  children: [
                    _typePill('Home', Icons.home_rounded),
                    _typePill('Work', Icons.work_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Category chips
              const Text('Category', style: AppTextStyles.subtitle),
              const SizedBox(height: AppSpacing.sm),
              FormField<String>(
                initialValue: _category,
                validator: (v) => v == null ? 'Select a category' : null,
                builder: (state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final c in AppCategories.list)
                          ChoiceChip(
                            showCheckmark: false,
                            avatar: Icon(AppCategories.icon(c),
                                size: 18,
                                color: _category == c
                                    ? Colors.white
                                    : AppColors.forCategory(c)),
                            label: Text(c),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _category == c
                                  ? Colors.white
                                  : Theme.of(context).colorScheme.onSurface,
                            ),
                            selected: _category == c,
                            selectedColor: AppColors.forCategory(c),
                            backgroundColor: AppColors.surfaceOf(context),
                            side: BorderSide(
                                color: _category == c
                                    ? AppColors.forCategory(c)
                                    : AppColors.borderOf(context)),
                            onSelected: (_) {
                              setState(() => _category = c);
                              state.didChange(c);
                            },
                          ),
                      ],
                    ),
                    if (state.hasError)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          state.errorText!,
                          style: const TextStyle(
                              color: AppColors.expense, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Title
              TextFormField(
                controller: _title,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(40)],
                decoration: const InputDecoration(
                  labelText: 'What was it for?',
                  prefixIcon: Icon(Icons.edit_note_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Title is required';
                  if (v.trim().length < 3) return 'Minimum 3 characters';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // Date
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    prefixIcon: Icon(Icons.event_rounded),
                    suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  child: Text(DateFormat('dd MMM yyyy').format(_date)),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEdit ? 'Update expense' : 'Save expense'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}