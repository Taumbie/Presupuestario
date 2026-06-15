import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/env.dart';
import '../../core/format/currency.dart';
import '../../core/format/dates.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_messages.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/client.dart';
import '../../domain/models/user_settings.dart';
import '../../data/repositories/budgets_repository.dart';
import '../shared/widgets/dialogs.dart';
import '../shared/widgets/money_input.dart';
import '../shared/widgets/primary_button.dart';
import '../shared/widgets/section_title.dart';
import 'widgets/budget_items_editor.dart';
import 'widgets/budget_totals_card.dart';
import 'widgets/client_picker_sheet.dart';

class BudgetFormScreen extends ConsumerStatefulWidget {
  const BudgetFormScreen({super.key, this.budgetId});
  final String? budgetId;

  @override
  ConsumerState<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends ConsumerState<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _materialsCtrl = TextEditingController(text: Env.defaultMaterialsNote);
  final _subtotalCtrl = TextEditingController();
  final _validityCtrl =
      TextEditingController(text: Env.defaultValidityDays.toString());
  final _executionCtrl =
      TextEditingController(text: Env.defaultExecutionDays.toString());
  final _taxRateCtrl =
      TextEditingController(text: (Env.defaultTaxRate * 100).toStringAsFixed(0));
  final List<TextEditingController> _itemCtrls = [TextEditingController()];

  DateTime _date = DateTime.now();
  Client? _selectedClient;
  int _subtotal = 0;
  double _taxRate = Env.defaultTaxRate;
  Budget? _existing;
  bool _loadingInitial = true;
  bool _saving = false;
  bool _initialized = false;

  bool get _isEdit => widget.budgetId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _materialsCtrl.dispose();
    _subtotalCtrl.dispose();
    _validityCtrl.dispose();
    _executionCtrl.dispose();
    _taxRateCtrl.dispose();
    for (final c in _itemCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    if (_isEdit) {
      final budget =
          await ref.read(budgetsRepositoryProvider).findByIdFull(widget.budgetId!);
      if (!mounted) return;
      if (budget != null) {
        _existing = budget;
        _date = budget.date;
        _selectedClient = budget.client;
        _subtotal = budget.subtotal;
        _subtotalCtrl.text = CurrencyFormatter.formatPlain(budget.subtotal);
        _taxRate = budget.taxRate;
        _taxRateCtrl.text = (budget.taxRate * 100).toStringAsFixed(0);
        _validityCtrl.text = budget.validityDays.toString();
        _executionCtrl.text = budget.executionDays.toString();
        _materialsCtrl.text = budget.materialsNote;
        _itemCtrls.clear();
        for (final item in budget.items) {
          _itemCtrls.add(TextEditingController(text: item.description));
        }
        if (_itemCtrls.isEmpty) _itemCtrls.add(TextEditingController());
      }
    } else {
      final settings =
          await ref.read(settingsRepositoryProvider).findById(userId);
      if (settings != null && mounted) {
        _applyDefaults(settings);
      }
    }
    _initialized = true;
    if (mounted) setState(() => _loadingInitial = false);
  }

  void _applyDefaults(UserSettings settings) {
    _taxRate = settings.defaultTaxRate;
    _taxRateCtrl.text = (settings.defaultTaxRate * 100).toStringAsFixed(0);
    _validityCtrl.text = settings.defaultValidityDays.toString();
    _executionCtrl.text = settings.defaultExecutionDays.toString();
  }

  Future<void> _pickClient() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final selected = await ClientPickerSheet.show(context, userId: userId);
    if (selected != null) {
      setState(() => _selectedClient = selected);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'CL'),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  void _addItem() {
    setState(() => _itemCtrls.add(TextEditingController()));
  }

  void _removeItem(int i) {
    final ctrl = _itemCtrls.removeAt(i);
    ctrl.dispose();
    setState(() {});
  }

  String? _validateBeforeSave() {
    if (_selectedClient == null) return 'Selecciona un cliente';
    final hasItem = _itemCtrls.any((c) => c.text.trim().isNotEmpty);
    if (!hasItem) return 'Agrega al menos una linea de detalle';
    if (_subtotal <= 0) return 'Ingresa el monto de la mano de obra';
    return null;
  }

  BudgetDraft _buildDraft() {
    final rate = double.tryParse(_taxRateCtrl.text.replaceAll(',', '.')) ?? 19;
    final validity =
        int.tryParse(_validityCtrl.text) ?? Env.defaultValidityDays;
    final execution =
        int.tryParse(_executionCtrl.text) ?? Env.defaultExecutionDays;

    return BudgetDraft(
      clientId: _selectedClient?.id,
      date: _date,
      validityDays: validity,
      executionDays: execution,
      subtotal: _subtotal,
      taxRate: (rate / 100).clamp(0.0, 1.0),
      materialsNote: _materialsCtrl.text,
      itemDescriptions: _itemCtrls.map((c) => c.text).toList(),
      status: _existing?.status ?? BudgetStatus.draft,
    );
  }

  Future<Budget?> _save() async {
    final validation = _validateBeforeSave();
    if (validation != null) {
      showErrorSnack(context, validation);
      return null;
    }
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return null;
    setState(() => _saving = true);
    try {
      final repo = ref.read(budgetsRepositoryProvider);
      final draft = _buildDraft();
      final saved = _isEdit && _existing != null
          ? await repo.updateFromDraft(current: _existing!, draft: draft)
          : await repo.createFromDraft(userId: userId, draft: draft);
      _existing = saved;
      return saved;
    } catch (e) {
      if (!mounted) return null;
      showErrorSnack(context, FriendlyError.from(e));
      return null;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveAndExit() async {
    final saved = await _save();
    if (!mounted || saved == null) return;
    showInfoSnack(context, 'Presupuesto guardado');
    context.pop();
  }

  Future<void> _saveAndPreview() async {
    final saved = await _save();
    if (!mounted || saved == null) return;
    if (_isEdit) {
      context.pushReplacement(AppRoutes.budgetDetail(saved.id));
    } else {
      context.pushReplacement(AppRoutes.budgetDetail(saved.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingInitial) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Editar presupuesto' : 'Nuevo presupuesto'),
        actions: [
          IconButton(
            tooltip: 'Cambiar fecha',
            icon: const Icon(Icons.event_outlined),
            onPressed: _pickDate,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            _HeaderCard(
              date: _date,
              numberLabel: _existing?.formattedNumber ?? 'Nuevo',
              clientName: _selectedClient?.name,
              onPickDate: _pickDate,
              onPickClient: _pickClient,
            ),
            const SizedBox(height: 24),
            const SectionTitle('DETALLE DEL TRABAJO'),
            BudgetItemsEditor(
              controllers: _itemCtrls,
              onAdd: _addItem,
              onRemove: _removeItem,
            ),
            const SizedBox(height: 24),
            const SectionTitle('MATERIALES'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: TextFormField(
                  controller: _materialsCtrl,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const SectionTitle('PLAZO Y VALIDEZ'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _executionCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Plazo ejecucion',
                          suffixText: 'dias',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _validityCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Validez',
                          suffixText: 'dias',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const SectionTitle('TOTALES'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    MoneyInput(
                      controller: _subtotalCtrl,
                      label: 'Mano de obra',
                      onChanged: (value) {
                        setState(() => _subtotal = value ?? 0);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _taxRateCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'IVA',
                              suffixText: '%',
                            ),
                            onChanged: (v) {
                              final rate = double.tryParse(v.replaceAll(',', '.'));
                              if (rate != null) {
                                setState(() =>
                                    _taxRate = (rate / 100).clamp(0.0, 1.0));
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            BudgetTotalsCard(subtotal: _subtotal, taxRate: _taxRate),
            const SizedBox(height: 32),
            PrimaryButton(
              label: 'Guardar y previsualizar',
              icon: Icons.picture_as_pdf_outlined,
              loading: _saving,
              onPressed: _saveAndPreview,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Guardar borrador',
              icon: Icons.save_outlined,
              onPressed: _saving ? null : _saveAndExit,
            ),
            const SizedBox(height: 8),
            if (!_initialized) const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.date,
    required this.numberLabel,
    required this.clientName,
    required this.onPickDate,
    required this.onPickClient,
  });

  final DateTime date;
  final String numberLabel;
  final String? clientName;
  final VoidCallback onPickDate;
  final VoidCallback onPickClient;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'PRESUPUESTO',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  numberLabel,
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onPickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.event_outlined, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Text(
                      DateFormats.long(date),
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const Divider(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onPickClient,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.person_outline, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        clientName ?? 'Selecciona un cliente',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: clientName == null ? scheme.error : null,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
