import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/currency.dart';
import '../../core/format/dates.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_messages.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/client.dart';
import '../shared/widgets/dialogs.dart';
import '../shared/widgets/empty_state.dart';
import '../shared/widgets/section_title.dart';

class ClientDetailScreen extends ConsumerWidget {
  const ClientDetailScreen({super.key, required this.clientId});
  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientAsync = ref.watch(_clientByIdProvider(clientId));
    final budgetsAsync = ref.watch(_clientBudgetsProvider(clientId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cliente'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(AppRoutes.clientEdit(clientId)),
            tooltip: 'Editar',
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'delete') {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Eliminar cliente',
                  message:
                      'Se borrara el cliente, pero los presupuestos asociados se conservan.',
                  confirmLabel: 'Eliminar',
                  destructive: true,
                );
                if (!ok) return;
                await ref.read(clientsRepositoryProvider).delete(clientId);
                if (!context.mounted) return;
                context.pop();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Eliminar cliente')),
            ],
          ),
        ],
      ),
      body: clientAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(FriendlyError.from(e))),
        data: (client) {
          if (client == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Cliente no encontrado',
              message: 'Es posible que se haya eliminado.',
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ClientCard(client: client),
                const SizedBox(height: 24),
                const SectionTitle('PRESUPUESTOS DE ESTE CLIENTE'),
                budgetsAsync.when(
                  loading: () =>
                      const Center(child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator())),
                  error: (e, _) => Text(FriendlyError.from(e)),
                  data: (budgets) {
                    if (budgets.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Aun no tiene presupuestos.',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: budgets
                          .map((b) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _BudgetTile(budget: b),
                              ))
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  const _ClientCard({required this.client});
  final Client client;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Text(
                    client.name.isEmpty
                        ? '?'
                        : client.name.characters.first.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (client.phone != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(client.phone!,
                              style: TextStyle(color: scheme.onSurfaceVariant)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (client.email != null || client.address != null) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 6),
              if (client.email != null)
                _InfoRow(icon: Icons.mail_outline, text: client.email!),
              if (client.address != null)
                _InfoRow(icon: Icons.location_on_outlined, text: client.address!),
            ],
            if (client.notes != null && client.notes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Notas',
                  style:
                      Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 4),
              Text(client.notes!),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _BudgetTile extends StatelessWidget {
  const _BudgetTile({required this.budget});
  final Budget budget;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
          child: const Icon(Icons.description_outlined),
        ),
        title: Text(
          budget.formattedNumber,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(DateFormats.list(budget.date)),
        trailing: Text(
          CurrencyFormatter.formatClp(budget.total),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        onTap: () => context.push(AppRoutes.budgetDetail(budget.id)),
      ),
    );
  }
}

final _clientByIdProvider =
    FutureProvider.family<Client?, String>((ref, id) async {
  return ref.watch(clientsRepositoryProvider).findById(id);
});

final _clientBudgetsProvider =
    FutureProvider.family<List<Budget>, String>((ref, clientId) async {
  return ref.watch(budgetsRepositoryProvider).findByClient(clientId);
});
