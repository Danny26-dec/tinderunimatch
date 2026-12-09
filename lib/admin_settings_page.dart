import 'package:flutter/material.dart';

import 'admin_stage2_widgets.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({
    super.key,
    required this.request,
    required this.fullAdministration,
  });

  final AdminRequest request;
  final bool fullAdministration;

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final email = TextEditingController();
  List<Map<String, dynamic>> administrators = [];
  String? cursor, error, notice;
  bool loading = true, saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.fullAdministration) loadAdministrators();
  }

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> loadAdministrators({bool next = false}) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.request('/staff/list', {
        if (next && cursor != null) 'cursor': cursor,
      });
      final rows =
          List<Map<String, dynamic>>.from(
                (result['items'] as List? ?? []).map(
                  (item) => Map<String, dynamic>.from(item as Map),
                ),
              )
              .where(
                (row) =>
                    row['role'] == 'administrador' && row['active'] == true,
              )
              .toList()
            ..sort(
              (a, b) =>
                  (b['owner'] == true ? 1 : 0) - (a['owner'] == true ? 1 : 0),
            );
      if (!mounted) return;
      setState(() {
        administrators = next ? [...administrators, ...rows] : rows;
        cursor = result['cursor'] as String?;
      });
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No se pudieron cargar los administradores.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> addAdministrator() async {
    final value = email.text.trim();
    if (value.isEmpty || saving) return;
    setState(() {
      saving = true;
      error = null;
      notice = null;
    });
    try {
      final result = await widget.request('/staff/grant', {'email': value});
      if (!mounted) return;
      if (result['existing'] == true) {
        await loadAdministrators();
        if (mounted) setState(() => notice = 'La cuenta ya es Administrador.');
      } else {
        email.clear();
        await loadAdministrators();
        if (mounted) setState(() => notice = 'Administrador agregado');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'No se pudo agregar. Verifica el correo y la cuenta.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> removeAdministrator(Map<String, dynamic> admin) async {
    if (admin['owner'] == true || saving) return;
    final submittedReason = await showDialog<String>(
      context: context,
      builder: (_) => const _RevokeAdministratorDialog(),
    );
    if (submittedReason == null || !mounted) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.request('/staff/revoke', {
        'email': admin['email'],
        'reason': submittedReason,
      });
      if (!mounted) return;
      await loadAdministrators();
      if (mounted)
        setState(() => notice = 'Permisos administrativos retirados');
    } catch (_) {
      if (mounted)
        setState(() => error = 'No se pudieron retirar los permisos.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.fullAdministration) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Esta sección requiere acceso completo de administración.',
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Agregar administrador',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  onSubmitted: (_) => addAdministrator(),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: saving ? null : addAdministrator,
                  icon: saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.person_add_alt_1),
                  label: const Text('Agregar administrador'),
                ),
              ],
            ),
          ),
        ),
        if (notice != null) ...[
          const SizedBox(height: 8),
          Text(notice!, style: TextStyle(color: theme.colorScheme.primary)),
        ],
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Administradores activos',
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Actualizar lista',
              onPressed: loading ? null : () => loadAdministrators(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (loading) const LinearProgressIndicator(),
        if (administrators.isEmpty && !loading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No hay administradores activos.'),
            ),
          ),
        for (final admin in administrators)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(
                  admin['owner'] == true
                      ? Icons.lock_outline
                      : Icons.admin_panel_settings_outlined,
                ),
              ),
              title: Text(
                (admin['displayName'] as String?)?.trim().isNotEmpty == true
                    ? admin['displayName'] as String
                    : admin['email'] as String? ?? 'Administrador',
              ),
              subtitle: Text(admin['email'] as String? ?? ''),
              trailing: admin['owner'] == true
                  ? const Text('Propietario')
                  : TextButton(
                      onPressed: saving
                          ? null
                          : () => removeAdministrator(admin),
                      child: const Text('Quitar'),
                    ),
            ),
          ),
        if (cursor != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: loading ? null : () => loadAdministrators(next: true),
              icon: const Icon(Icons.expand_more),
              label: const Text('Mostrar más'),
            ),
          ),
      ],
    );
  }
}

class _RevokeAdministratorDialog extends StatefulWidget {
  const _RevokeAdministratorDialog();

  @override
  State<_RevokeAdministratorDialog> createState() =>
      _RevokeAdministratorDialogState();
}

class _RevokeAdministratorDialogState
    extends State<_RevokeAdministratorDialog> {
  final reason = TextEditingController();

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Quitar administrador'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '\u00BFEst\u00E1 seguro de quitar los permisos administrativos de esta cuenta?',
        ),
        const SizedBox(height: 14),
        TextField(
          controller: reason,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Motivo'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      ListenableBuilder(
        listenable: reason,
        builder: (context, _) => FilledButton(
          onPressed: reason.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, reason.text.trim()),
          child: const Text('Confirmar'),
        ),
      ),
    ],
  );
}
