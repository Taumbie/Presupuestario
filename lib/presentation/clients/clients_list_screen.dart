import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_messages.dart';
import '../../domain/models/client.dart';
import '../shared/widgets/empty_state.dart';

class ClientsListScreen extends ConsumerStatefulWidget {
  const ClientsListScreen({super.key});

  @override
  ConsumerState<ClientsListScreen> createState() => _ClientsListScreenState();
}

class _ClientsListScreenState extends ConsumerState<ClientsListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final clientsAsync = ref.watch(_clientsStreamProvider(userId));
    final filtered = clientsAsync.maybeWhen(
      data: (list) {
        if (_query.trim().isEmpty) return list;
        final q = _query.trim().toLowerCase();
        return list.where((c) {
          return c.name.toLowerCase().contains(q) ||
              (c.phone ?? '').toLowerCase().contains(q) ||
              (c.email ?? '').toLowerCase().contains(q);
        }).toList();
      },
      orElse: () => <Client>[],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o telefono',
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
            child: clientsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(FriendlyError.from(e))),
              data: (_) {
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.people_outline,
                    title: _query.isEmpty
                        ? 'Aun no tienes clientes'
                        : 'Sin resultados',
                    message: _query.isEmpty
                        ? 'Agrega tu primer cliente para usarlo en los presupuestos.'
                        : 'Intenta con otra busqueda.',
                    actionLabel: _query.isEmpty ? 'Nuevo cliente' : null,
                    action: _query.isEmpty
                        ? () => context.push(AppRoutes.clientNew)
                        : null,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final c = filtered[i];
                    return _ClientTile(client: c);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.clientNew),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo cliente'),
      ),
    );
  }
}

class _ClientTile extends StatelessWidget {
  const _ClientTile({required this.client});
  final Client client;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          child: Text(
            client.name.isEmpty ? '?' : client.name.characters.first.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        title: Text(
          client.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(client.phone ?? client.email ?? 'Sin telefono'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(AppRoutes.clientDetail(client.id)),
      ),
    );
  }
}

final _clientsStreamProvider =
    StreamProvider.family<List<Client>, String>((ref, userId) {
  return ref.watch(clientsRepositoryProvider).watchAll(userId);
});
