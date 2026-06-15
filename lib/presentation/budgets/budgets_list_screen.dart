import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/currency.dart';
import '../../core/format/dates.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_messages.dart';
import '../../domain/models/budget.dart';
import '../shared/widgets/dialogs.dart';
import '../shared/widgets/empty_state.dart';

class BudgetsListScreen extends ConsumerStatefulWidget {
  const BudgetsListScreen({super.key});

  @override
  ConsumerState<BudgetsListScreen> createState() => _BudgetsListScreenState();
}

class _BudgetsListScreenState extends ConsumerState<BudgetsListScreen> {
  String _query = '';

  Future<void> _refresh() async {
    ref.invalidate(_budgetsListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final budgetsAsync = _query.trim().isEmpty
        ? ref.watch(_budgetsListProvider(userId))
        : ref.watch(_budgetsSearchProvider((userId: userId, query: _query)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Presupuestos'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar por cliente, numero o detalle',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _query = ''),
                      ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: budgetsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ListView(
                  children: [Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(FriendlyError.from(e)),
                  )],
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return ListView(
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: _query.isEmpty
                                ? 'Aun no tienes presupuestos'
                                : 'Sin resultados',
                            message: _query.isEmpty
                                ? 'Crea tu primer presupuesto profesional en segundos.'
                                : 'Intenta con otra busqueda.',
                            actionLabel: _query.isEmpty ? 'Nuevo presupuesto' : null,
                            action: _query.isEmpty
                                ? () => context.push(AppRoutes.budgetNew)
                                : null,
                          ),
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _BudgetCard(
                      budget: list[i],
                      onDuplicate: () => _duplicate(list[i]),
                      onDelete: () => _confirmDelete(list[i]),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.budgetNew),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
    );
  }

  Future<void> _duplicate(Budget budget) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    try {
      final source = await ref
          .read(budgetsRepositoryProvider)
          .findByIdFull(budget.id);
      if (source == null) return;
      final created = await ref
          .read(budgetsRepositoryProvider)
          .duplicate(userId: userId, source: source);
      if (!mounted) return;
      showInfoSnack(context, 'Presupuesto duplicado como ${created.formattedNumber}');
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, FriendlyError.from(e));
    }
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
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, FriendlyError.from(e));
    }
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.onDuplicate,
    required this.onDelete,
  });

  final Budget budget;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clientName = budget.client?.name ?? 'Sin cliente';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(AppRoutes.budgetDetail(budget.id)),
        onLongPress: () => _showMenu(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      budget.formattedNumber,
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormats.list(budget.date),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatClp(budget.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _StatusChip(status: budget.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Duplicar'),
              onTap: () {
                Navigator.pop(context);
                onDuplicate();
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error),
              title: Text(
                'Eliminar',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              onTap: () {
                Navigator.pop(context);
                onDelete();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Color bg;
    Color fg;
    switch (status) {
      case BudgetStatus.draft:
        bg = scheme.surfaceContainerHighest;
        fg = scheme.onSurfaceVariant;
        break;
      case BudgetStatus.sent:
        bg = scheme.tertiaryContainer;
        fg = scheme.onTertiaryContainer;
        break;
      case BudgetStatus.accepted:
        bg = Colors.green.shade100;
        fg = Colors.green.shade900;
        break;
      case BudgetStatus.rejected:
        bg = scheme.errorContainer;
        fg = scheme.onErrorContainer;
        break;
      case BudgetStatus.expired:
        bg = Colors.orange.shade100;
        fg = Colors.orange.shade900;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

final _budgetsListProvider =
    FutureProvider.family<List<Budget>, String>((ref, userId) async {
  ref.watch(_budgetsRefreshTickerProvider(userId));
  return ref.watch(budgetsRepositoryProvider).findAllWithClient(userId);
});

final _budgetsRefreshTickerProvider =
    StreamProvider.family<List<Budget>, String>((ref, userId) {
  return ref
      .watch(budgetsRepositoryProvider)
      .watchAll(userId);
});

typedef _SearchArgs = ({String userId, String query});

final _budgetsSearchProvider =
    FutureProvider.family<List<Budget>, _SearchArgs>((ref, args) async {
  ref.watch(_budgetsRefreshTickerProvider(args.userId));
  return ref.watch(budgetsRepositoryProvider).search(args.userId, args.query);
});
