import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../core/providers.dart';
import '../../domain/models/budget_item.dart';
import '../../domain/models/user_settings.dart';
import '../../data/backup/backup_service.dart';
import '../../data/local/mappers.dart';
import '../shared/widgets/dialogs.dart';
import '../shared/widgets/primary_button.dart';
import '../shared/widgets/section_title.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _businessKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _contact = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _validity = TextEditingController();
  final _execution = TextEditingController();
  final _taxRate = TextEditingController();

  UserSettings? _current;
  UserSettings? _lastLoaded;
  bool _saving = false;
  bool _exporting = false;
  bool _importing = false;

  @override
  void dispose() {
    _business.dispose();
    _contact.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _validity.dispose();
    _execution.dispose();
    _taxRate.dispose();
    super.dispose();
  }

  void _fill(UserSettings s) {
    if (_lastLoaded == s) return;
    _lastLoaded = s;
    _current = s;
    _business.text = s.businessName;
    _contact.text = s.contactName ?? '';
    _phone.text = s.phone ?? '';
    _email.text = s.email ?? '';
    _address.text = s.address ?? '';
    _validity.text = s.defaultValidityDays.toString();
    _execution.text = s.defaultExecutionDays.toString();
    _taxRate.text = (s.defaultTaxRate * 100).toStringAsFixed(0);
  }

  Future<void> _save() async {
    if (_current == null) return;
    if (!_businessKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final rate = double.tryParse(_taxRate.text.replaceAll(',', '.')) ?? 19;
      final validity = int.tryParse(_validity.text) ?? _current!.defaultValidityDays;
      final execution = int.tryParse(_execution.text) ?? _current!.defaultExecutionDays;
      final updated = _current!.copyWith(
        businessName: _business.text.trim(),
        contactName: _contact.text.trim().isEmpty ? null : _contact.text.trim(),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        email: _email.text.trim().isEmpty ? null : _email.text.trim(),
        address: _address.text.trim().isEmpty ? null : _address.text.trim(),
        defaultValidityDays: validity,
        defaultExecutionDays: execution,
        defaultTaxRate: (rate / 100).clamp(0.0, 1.0),
        updatedAt: DateTime.now(),
      );
      await ref.read(settingsRepositoryProvider).save(updated);
      if (!mounted) return;
      showInfoSnack(context, 'Datos guardados');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _exportBackup() async {
    final current = _current;
    if (current == null) return;
    setState(() => _exporting = true);
    try {
      final clientsRepo = ref.read(clientsRepositoryProvider);
      final budgetsRepo = ref.read(budgetsRepositoryProvider);
      final clients = await clientsRepo.findAll(current.userId);
      final budgets = await budgetsRepo.findAllWithClient(current.userId);
      final budgetItems = <BudgetItem>[];
      for (final b in budgets) {
        final full = await budgetsRepo.findByIdFull(b.id);
        if (full != null) budgetItems.addAll(full.items);
      }
      final service = BackupService();
      final bundle = await service.buildBundle(
        settings: current,
        clients: clients,
        budgets: budgets,
        budgetItems: budgetItems,
      );
      final result = await service.exportToFile(bundle);
      final fileName = p.basename(result.path);
      if (!mounted) return;
      final xFile = kIsWeb
          ? XFile.fromData(
              await File(result.path).readAsBytes(),
              name: fileName,
              mimeType: 'application/json',
            )
          : XFile(result.path, mimeType: 'application/json', name: fileName);
      await Share.shareXFiles(
        [xFile],
        text: 'Respaldo de Presupuestario',
        subject: 'Respaldo Presupuestario',
      );
      if (!mounted) return;
      showInfoSnack(context,
          'Respaldo generado (${(result.bytes / 1024).toStringAsFixed(1)} KB).');
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, 'No se pudo exportar el respaldo: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _importing = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        setState(() => _importing = false);
        return;
      }
      final file = result.files.single;
      String content;
      if (file.bytes != null) {
        content = String.fromCharCodes(file.bytes!);
      } else if (file.path != null) {
        content = await File(file.path!).readAsString();
      } else {
        throw const FormatException('No se pudo leer el archivo.');
      }
      final data = BackupData.decode(content);
      if (!mounted) return;
      final confirmed = await showConfirmDialog(
        context,
        title: 'Restaurar respaldo',
        message:
            'Se reemplazaran todos los datos locales por los del archivo.\n\n'
            'Clientes: ${data.clients.length}\n'
            'Presupuestos: ${data.budgets.length}\n\n'
            'Esta accion no se puede deshacer.',
        confirmLabel: 'Restaurar',
        destructive: true,
      );
      if (!confirmed) {
        setState(() => _importing = false);
        return;
      }
      final db = ref.read(appDatabaseProvider);
      await db.transaction(() async {
        await db.settingsDao.deleteAll();
        await db.clientsDao.deleteAllForUser(data.settings.userId);
        await db.budgetsDao.deleteItemsForBudget('__any__');
        await db.budgetsDao.hardDeleteBudget('__any__');

        await db.settingsDao.upsert(userSettingsToCompanion(data.settings));
        await db.clientsDao.upsertAll(
          data.clients.map(clientToCompanion).toList(),
        );
        await db.budgetsDao.upsertBudgets(
          data.budgets.map(budgetToCompanion).toList(),
        );
        await db.budgetsDao.upsertItems(
          data.budgetItems.map(budgetItemToCompanion).toList(),
        );
      });
      ref.invalidate(currentUserIdProvider);
      if (!mounted) return;
      showInfoSnack(context,
          'Respaldo restaurado: ${data.clients.length} clientes, ${data.budgets.length} presupuestos.');
      // ignore: use_build_context_synchronously
      Future.microtask(() {
        if (mounted) Navigator.of(context).pop();
      });
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, 'No se pudo restaurar: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final settingsAsync = ref.watch(_settingsStreamProvider(userId));

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (settings) {
          if (settings == null) {
            return const Center(child: CircularProgressIndicator());
          }
          _fill(settings);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Form(
              key: _businessKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('MI NEGOCIO'),
                  FormCard(children: [
                    TextFormField(
                      controller: _business,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del negocio',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contact,
                      decoration: const InputDecoration(
                        labelText: 'Tu nombre',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Telefono',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _address,
                      decoration: const InputDecoration(
                        labelText: 'Direccion',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  const SectionTitle('VALORES POR DEFECTO'),
                  FormCard(children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _taxRate,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'IVA',
                              suffixText: '%',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _validity,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Validez',
                              suffixText: 'dias',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _execution,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Plazo',
                              suffixText: 'dias',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ]),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Guardar cambios',
                    loading: _saving,
                    onPressed: _save,
                  ),
                  const SizedBox(height: 32),
                  const SectionTitle('RESPALDO'),
                  FormCard(children: [
                    const Text(
                      'Tus datos viven solo en este celular. Te recomendamos exportar '
                      'un respaldo periodicamente (Drive, correo, etc.) y volver a '
                      'importarlo si cambias de dispositivo.',
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _exporting ? null : _exportBackup,
                      icon: _exporting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_outlined),
                      label: Text(_exporting ? 'Exportando...' : 'Exportar respaldo'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _importing ? null : _importBackup,
                      icon: _importing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_outlined),
                      label: Text(_importing ? 'Restaurando...' : 'Restaurar respaldo'),
                    ),
                  ]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

final _settingsStreamProvider =
    StreamProvider.family<UserSettings?, String>((ref, userId) {
  return ref.watch(settingsRepositoryProvider).watchById(userId);
});
