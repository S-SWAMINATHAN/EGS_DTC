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

  /// Categories for the selected type. An older entry keeps its own category
  /// even if it is not in the list.
  List<String> get _categoryChoices {
    final list = [...AppCategories.forType(_type)];
    final c = _category;
    if (c != null && !list.contains(c)) list.insert(0, c);
    return list;
  }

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
    final scheme = Theme.of(context).colorScheme;
    final activeColor = AppColors.isDark(context)
        ? scheme.primary
        : scheme.secondary;
    final activeTextColor = AppColors.isDark(context)
        ? scheme.onPrimary
        : scheme.onSecondary;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _type = t;
          if (_category != null &&
              !AppCategories.forType(t).contains(_category)) {
            _category = null;
          }
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: sel ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: sel
                    ? activeTextColor
                    : AppColors.textSecondaryOf(context),
              ),
              const SizedBox(width: 6),
              Text(
                t,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: sel
                      ? activeTextColor
                      : AppColors.textSecondaryOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = AppColors.isDark(context);
    final amountSurface = isDark ? scheme.primaryContainer : scheme.primary;
    final amountText = isDark ? scheme.onPrimaryContainer : scheme.onPrimary;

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
                  vertical: AppSpacing.lg,
                  horizontal: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: amountSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                ),
                child: Column(
                  children: [
                    Text(
                      'Amount',
                      style: AppTextStyles.subtitleOf(context)
                          .copyWith(color: amountText.withValues(alpha: 0.78)),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '₹',
                          key: Key('rupee-symbol'),
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            color: amountText,
                            height: 1,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 90,
                            maxWidth: 240,
                          ),
                          child: IntrinsicWidth(
                            child: TextFormField(
                              controller: _amount,
                              textInputAction: TextInputAction.next,
                              textAlignVertical: TextAlignVertical.center,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                color: amountText,
                              ),
                              cursorColor: amountText,
                              decoration: InputDecoration(
                                hintText: '0.00',
                                hintStyle: TextStyle(
                                  color: amountText.withValues(alpha: 0.45),
                                ),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                errorStyle: TextStyle(color: amountText),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Amount is required';
                                }
                                final n = double.tryParse(v.trim());
                                if (n == null) return 'Enter a valid number';
                                if (n <= 0) {
                                  return 'Amount must be greater than 0';
                                }
                                if (n > 10000000) return 'Amount is too large';
                                return null;
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Type
              Text('Type', style: AppTextStyles.subtitleOf(context)),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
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
              Text('Category', style: AppTextStyles.subtitleOf(context)),
              const SizedBox(height: AppSpacing.sm),
              FormField<String>(
                key: ValueKey(_type),
                initialValue: _category,
                validator: (v) => v == null ? 'Select a category' : null,
                builder: (state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return GridView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: AppSpacing.sm,
                                crossAxisSpacing: AppSpacing.sm,
                                mainAxisExtent: 72,
                              ),
                          children: [
                            for (final c in _categoryChoices)
                              _CategoryTile(
                                name: c,
                                selected: _category == c,
                                onTap: () {
                                  setState(() => _category = c);
                                  state.didChange(c);
                                },
                              ),
                          ],
                        );
                      },
                    ),
                    if (state.hasError)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          state.errorText!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12,
                          ),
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Date', style: AppTextStyles.subtitleOf(context)),
                  const SizedBox(height: AppSpacing.sm),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.event_rounded),
                        suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
                      ),
                      child: Text(DateFormat('dd MMM yyyy').format(_date)),
                    ),
                  ),
                ],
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

class _CategoryTile extends StatelessWidget {
  final String name;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryTile({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.secondary;
    final primary = scheme.primary;
    final radius = BorderRadius.circular(16);
    return Material(
      color: selected ? primary : AppColors.surfaceOf(context),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? primary : AppColors.borderOf(context),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                AppCategories.icon(name),
                size: 22,
                color: selected
                    ? Theme.of(context).colorScheme.onPrimary
                    : accent,
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Theme.of(context).colorScheme.onPrimary
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
