import 'package:flutter/material.dart';
import '../models/finance_models.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionType initialType;
  final FinanceTransaction? existing;
  final String? prefilledEntity;

  const AddTransactionScreen({
    super.key,
    required this.initialType,
    this.existing,
    this.prefilledEntity,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TransactionType _type;
  late TextEditingController _amountCtrl;
  late TextEditingController _entityCtrl;
  late TextEditingController _notesCtrl;
  late String _selectedCategory;
  late DateTime _selectedDate;
  List<String> _savedEntities = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _type = ex?.type ?? widget.initialType;
    _amountCtrl = TextEditingController(
      text: ex != null ? ex.amount.toStringAsFixed(2) : '',
    );
    _entityCtrl = TextEditingController(
      text: ex?.entityName ?? widget.prefilledEntity ?? '',
    );
    _notesCtrl = TextEditingController(text: ex?.notes ?? '');
    _selectedDate = ex?.date ?? DateTime.now();
    _selectedCategory = ex?.category ?? _categoriesFor(_type).first.name;
    _loadEntities();
  }

  List<CategoryMeta> _categoriesFor(TransactionType t) {
    return t == TransactionType.income
        ? FinanceCategories.incomeCategories
        : FinanceCategories.expenseCategories;
  }

  Future<void> _loadEntities() async {
    final names = await DatabaseService.instance.getSavedEntityNames();
    if (mounted) {
      setState(() => _savedEntities = names);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _entityCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2010),
      lastDate: DateTime(2100),
      locale: const Locale('it', 'IT'),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );
    if (!mounted) return;

    setState(() {
      _selectedDate = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _selectedDate.hour,
        time?.minute ?? _selectedDate.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final parsedAmount = double.parse(
      _amountCtrl.text.trim().replaceAll(',', '.'),
    );

    final tx = FinanceTransaction(
      id: widget.existing?.id,
      type: _type,
      amount: parsedAmount,
      category: _selectedCategory,
      entityName: _entityCtrl.text.trim(),
      date: _selectedDate,
      notes: _notesCtrl.text.trim(),
    );

    if (widget.existing == null) {
      await DatabaseService.instance.insertTransaction(tx);
    } else {
      await DatabaseService.instance.updateTransaction(tx);
    }

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _delete() async {
    final id = widget.existing?.id;
    if (id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Elimina movimento'),
        content: const Text('Vuoi eliminare definitivamente questo record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.expense),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseService.instance.deleteTransaction(id);
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _type == TransactionType.income;
    final accent = isIncome ? AppColors.income : AppColors.expense;
    final categories = _categoriesFor(_type);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? (isIncome ? 'Nuova Entrata' : 'Nuova Uscita')
              : 'Modifica Movimento',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // Type switch
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TypeTab(
                      label: 'Entrata',
                      icon: Icons.arrow_downward_rounded,
                      active: isIncome,
                      activeColor: AppColors.income,
                      onTap: () {
                        setState(() {
                          _type = TransactionType.income;
                          _selectedCategory =
                              FinanceCategories.incomeCategories.first.name;
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: _TypeTab(
                      label: 'Uscita',
                      icon: Icons.arrow_upward_rounded,
                      active: !isIncome,
                      activeColor: AppColors.expense,
                      onTap: () {
                        setState(() {
                          _type = TransactionType.expense;
                          _selectedCategory =
                              FinanceCategories.expenseCategories.first.name;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Amount
            const Text(
              'Importo (€)',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
              decoration: InputDecoration(
                prefixText: '€ ',
                prefixStyle: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
                hintText: '0.00',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Inserisci un importo';
                final parsed = double.tryParse(v.trim().replaceAll(',', '.'));
                if (parsed == null || parsed <= 0) {
                  return 'Inserisci un importo valido (> 0)';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),

            // Entity with Autocomplete
            Text(
              isIncome ? 'Da chi hai ricevuto?' : 'A chi hai versato / negozio?',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Autocomplete<String>(
              initialValue: TextEditingValue(text: _entityCtrl.text),
              optionsBuilder: (TextEditingValue textEditingValue) {
                final q = textEditingValue.text.trim().toLowerCase();
                if (q.isEmpty) return _savedEntities.take(8);
                return _savedEntities.where(
                  (e) => e.toLowerCase().contains(q),
                );
              },
              onSelected: (selection) {
                _entityCtrl.text = selection;
              },
              fieldViewBuilder: (ctx, ctrl, focusNode, onSubmit) {
                ctrl.addListener(() {
                  if (_entityCtrl.text != ctrl.text) {
                    _entityCtrl.text = ctrl.text;
                  }
                });
                return TextFormField(
                  controller: ctrl,
                  focusNode: focusNode,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: isIncome
                        ? 'Es. Azienda, Marco, Stato...'
                        : 'Es. Amazon, Conad, Steam...',
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.skyBlue,
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Inserisci il nome dell\'entità';
                    }
                    return null;
                  },
                );
              },
              optionsViewBuilder: (ctx, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    color: AppColors.surfaceElevated,
                    elevation: 6,
                    borderRadius: BorderRadius.circular(14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 210),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        shrinkWrap: true,
                        itemCount: options.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (_, idx) {
                          final option = options.elementAt(idx);
                          return ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.history_rounded,
                              size: 18,
                              color: AppColors.skyBlue,
                            ),
                            title: Text(option),
                            onTap: () => onSelected(option),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),

            // Category chips
            Text(
              isIncome ? 'Origine entrata' : 'Tipo di spesa',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = _selectedCategory == cat.name;
                return InkWell(
                  onTap: () => setState(() => _selectedCategory = cat.name),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? cat.color.withValues(alpha: 0.18)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? cat.color : AppColors.border,
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(cat.icon, size: 16, color: cat.color),
                        const SizedBox(width: 6),
                        Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            // Date & Time
            const Text(
              'Quando',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDateTime,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: AppColors.skyBlue,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      AppFormatters.dateTime(_selectedDate),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.edit_calendar_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Notes
            const Text(
              'Note aggiuntive (opzionale)',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Aggiungi dettagli, ricevuta, motivo...',
              ),
            ),
            const SizedBox(height: 28),

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.existing == null
                            ? 'Salva Movimento'
                            : 'Aggiorna Movimento',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _TypeTab({
    required this.label,
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? activeColor.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: active ? Border.all(color: activeColor.withValues(alpha: 0.6)) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? activeColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: active ? activeColor : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
