import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/utils/error_messages.dart';
import '../../../domain/models/client.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/primary_button.dart';

class ClientPickerSheet extends ConsumerStatefulWidget {
  const ClientPickerSheet({super.key, required this.userId});
  final String userId;

  static Future<Client?> show(BuildContext context, {required String userId}) {
    return showModalBottomSheet<Client>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ClientPickerSheet(userId: userId),
    );
  }

  @override
  ConsumerState<ClientPickerSheet> createState() => _ClientPickerSheetState();
}

class _ClientPickerSheetState extends ConsumerState<ClientPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final asyncClients = ref.watch(_pickerClientsProvider(widget.userId));

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      expand: false,
      builder: (_, controller) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text(
                  'Elegir cliente',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Buscar cliente',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _createNew,
                    icon: const Icon(Icons.add),
                    label: const Text('Crear nuevo cliente'),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: asyncClients.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text(FriendlyError.from(e))),
                  data: (clients) {
                    final filtered = _query.trim().isEmpty
                        ? clients
                        : clients
                            .where((c) => c.name
                                .toLowerCase()
                                .contains(_query.trim().toLowerCase()))
                            .toList();
                    if (filtered.isEmpty) {
                      return const EmptyState(
                        icon: Icons.person_search,
                        title: 'Sin clientes',
                        message: 'Crea un cliente nuevo para continuar.',
                      );
                    }
                    return ListView.separated(
                      controller: controller,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, indent: 16, endIndent: 16),
                      itemBuilder: (_, i) {
                        final c = filtered[i];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(c.name.isEmpty
                                ? '?'
                                : c.name.characters.first.toUpperCase()),
                          ),
                          title: Text(c.name),
                          subtitle: c.phone != null ? Text(c.phone!) : null,
                          onTap: () => Navigator.of(context).pop(c),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _createNew() async {
    final client = await showDialog<Client>(
      context: context,
      builder: (_) => _NewClientDialog(userId: widget.userId),
    );
    if (client != null && mounted) {
      Navigator.of(context).pop(client);
    }
  }
}

class _NewClientDialog extends ConsumerStatefulWidget {
  const _NewClientDialog({required this.userId});
  final String userId;

  @override
  ConsumerState<_NewClientDialog> createState() => _NewClientDialogState();
}

class _NewClientDialogState extends ConsumerState<_NewClientDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final client = await ref.read(clientsRepositoryProvider).create(
            userId: widget.userId,
            name: _name.text,
            phone: _phone.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(client);
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, FriendlyError.from(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo cliente'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Telefono (opcional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        PrimaryButton(
          label: 'Crear',
          loading: _saving,
          fullWidth: false,
          onPressed: _save,
        ),
      ],
    );
  }
}

final _pickerClientsProvider =
    StreamProvider.family<List<Client>, String>((ref, userId) {
  return ref.watch(clientsRepositoryProvider).watchAll(userId);
});
