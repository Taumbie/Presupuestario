import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format/currency.dart';
import '../../core/format/dates.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_messages.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/user_settings.dart';
import '../shared/pdf/budget_pdf.dart';
import '../shared/widgets/dialogs.dart';
import '../shared/widgets/empty_state.dart';
import '../shared/widgets/primary_button.dart';

class BudgetDetailScreen extends ConsumerStatefulWidget {
  const BudgetDetailScreen({super.key, required this.budgetId});
  final String budgetId;

  @override
  ConsumerState<BudgetDetailScreen> createState() => _BudgetDetailScreenState();
}

class _BudgetDetailScreenState extends ConsumerState<BudgetDetailScreen> {
  bool _busy = false;

  Future<Uint8List?> _generatePdf(Budget budget, UserSettings settings) async {
    try {
      final pdf = await BudgetPdfBuilder.build(
        BudgetPdfData(
          budget: budget,
          client: budget.client,
          settings: settings,
        ),
      );
      return pdf.save();
    } catch (e) {
      if (!mounted) return null;
      showErrorSnack(context, FriendlyError.from(e));
      return null;
    }
  }

  Future<void> _print(Budget budget, UserSettings settings) async {
    setState(() => _busy = true);
    try {
      await Printing.layoutPdf(
        name: _filename(budget),
        onLayout: (format) async {
          final bytes = await _generatePdf(budget, settings);
          return bytes ?? Uint8List(0);
        },
      );
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, FriendlyError.from(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(Budget budget, UserSettings settings) async {
    setState(() => _busy = true);
    try {
      final bytes = await _generatePdf(budget, settings);
      if (bytes == null) return;
      final fileName = _filename(budget);
      final xFile = kIsWeb
          ? XFile.fromData(bytes, name: fileName, mimeType: 'application/pdf')
          : await _writePdfTemp(bytes, fileName);
      await Share.shareXFiles(
        [xFile],
        text: 'Presupuesto ${budget.formattedNumber}',
        subject: 'Presupuesto ${budget.formattedNumber}',
      );
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, FriendlyError.from(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<XFile> _writePdfTemp(Uint8List bytes, String fileName) async {
    final dir = await getTemporaryDirectory();
    final filePath = p.join(dir.path, fileName);
    final file = await File(filePath).writeAsBytes(bytes);
    return XFile(file.path, mimeType: 'application/pdf', name: fileName);
  }

  String _filename(Budget budget) {
    final name = budget.client?.name ?? 'cliente';
    final clean = name
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\- ]'), '')
        .replaceAll(' ', '_')
        .toLowerCase();
    final num = budget.number.toString().padLeft(4, '0');
    return 'Presupuesto_${num}_$clean.pdf';
  }

  Future<void> _confirmDelete(Budget budget) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Eliminar presupuesto',
      message: 'Esta accion no se puede deshacer.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(budgetsRepositoryProvider).delete(budget.id);
      if (!mounted) return;
      showInfoSnack(context, 'Presupuesto eliminado');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, FriendlyError.from(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final budgetAsync = ref.watch(_budgetDetailProvider(widget.budgetId));
    final settingsAsync = ref.watch(_settingsForPdfProvider(userId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Presupuesto'),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(AppRoutes.budgetEdit(widget.budgetId)),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'delete') {
                budgetAsync.whenData((b) {
                  if (b != null) _confirmDelete(b);
                });
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Eliminar')),
            ],
          ),
        ],
      ),
      body: budgetAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(FriendlyError.from(e))),
        data: (budget) {
          if (budget == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Presupuesto no encontrado',
              message: 'Es posible que se haya eliminado.',
            );
          }
          final settings = settingsAsync.maybeWhen(
            data: (s) => s,
            orElse: () => null,
          );

          return Column(
            children: [
              Expanded(
                child: settings == null
                    ? const Center(child: CircularProgressIndicator())
                    : PdfPreview(
                        build: (format) async =>
                            (await _generatePdf(budget, settings)) ??
                            Uint8List(0),
                        canChangeOrientation: false,
                        canChangePageFormat: false,
                        canDebug: false,
                        allowPrinting: false,
                        allowSharing: false,
                        pdfPreviewPageDecoration: const BoxDecoration(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 12),
                      ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              budget.formattedNumber,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatClp(budget.total),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${budget.client?.name ?? 'Sin cliente'}  -  ${DateFormats.list(budget.date)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: 'Compartir',
                              icon: Icons.share_outlined,
                              loading: _busy,
                              onPressed: settings == null
                                  ? null
                                  : () => _share(budget, settings),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SecondaryButton(
                              label: 'Imprimir',
                              icon: Icons.print_outlined,
                              loading: _busy,
                              onPressed: settings == null
                                  ? null
                                  : () => _print(budget, settings),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

final _budgetDetailProvider =
    FutureProvider.family.autoDispose<Budget?, String>((ref, id) async {
  return ref.watch(budgetsRepositoryProvider).findByIdFull(id);
});

final _settingsForPdfProvider =
    FutureProvider.family<UserSettings?, String>((ref, userId) async {
  return ref.watch(settingsRepositoryProvider).findById(userId);
});
