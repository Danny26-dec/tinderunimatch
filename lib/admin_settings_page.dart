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
  Map<String, dynamic>? account;
  String? cursor, error;
  bool loading = true, searching = false, saving = false;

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
      final rows = List<Map<String, dynamic>>.from(
        (result['items'] as List? ?? []).map(
          (item) => Map<String, dynamic>.from(item as Map),
        ),
      ).where((row) => row['role'] == 'administrador' && row['active'] == true);
      if (!mounted) return;
      setState(() {
        administrators = next ? [...administrators, ...rows] : rows.toList();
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

  Future<void> searchAccount() async {
    final value = email.text.trim();
    if (value.isEmpty || searching || saving) return;
    setState(() {
      searching = true;
      account = null;
      error = null;
    });
    try {
      final result = await widget.request('/staff/lookup', {'email': value});
      if (mounted) {
        setState(
          () => account = Map<String, dynamic>.from(result['account'] as Map),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No encontramos una cuenta con ese correo.');
      }
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  Future<void> changeAccess({required bool grant}) async {
    final selected = account;
    if (selected == null || saving || selected['owner'] == true) return;
    if (!grant) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Quitar permisos administrativos?'),
          content: Text(
            '${selected['email']} conservará su cuenta como Usuario. No se eliminarán sus datos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Quitar permisos'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = await widget.request(
        grant ? '/staff/grant' : '/staff/revoke',
        {
          'email': selected['email'],
          if (grant) 'role': 'administrador',
          if (grant) 'permissions': ['team'],
        },
      );
      if (!mounted) return;
      final pending = result['claimsRefreshPending'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            grant
                ? result['existing'] == true
                      ? 'La cuenta ya tiene permisos de Administrador.'
                      : 'Permisos de Administrador añadidos.'
                : pending
                ? 'Permisos retirados. La sesión de la cuenta se actualizará pronto.'
                : 'Permisos retirados. La cuenta conserva sus datos.',
          ),
        ),
      );
      if (grant) {
        email.clear();
        setState(() => account = null);
      } else {
        setState(() => account = {...selected, 'administrator': false});
      }
      await loadAdministrators();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'No se pudo actualizar el acceso. Inténtalo de nuevo.',
        );
      }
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
                Text('Administradores', style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                const Text(
                  'Busca una cuenta registrada para añadir o quitar permisos.',
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.search,
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        onSubmitted: (_) => searchAccount(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Buscar cuenta',
                      onPressed: searching || saving ? null : searchAccount,
                      icon: searching
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search),
                    ),
                  ],
                ),
                if (account case final result?) ...[
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: Text(
                      (result['displayName'] as String?)?.trim().isNotEmpty ==
                              true
                          ? result['displayName'] as String
                          : result['email'] as String? ?? 'Cuenta registrada',
                    ),
                    subtitle: Text(
                      '${result['email'] ?? ''} · ${result['administrator'] == true ? 'Administrador' : 'Usuario'}',
                    ),
                  ),
                  if (result['owner'] == true)
                    const Text('La cuenta propietaria está protegida.')
                  else if (result['disabled'] == true ||
                      result['active'] != true)
                    const Text('La cuenta no está activa.')
                  else if (result['emailVerified'] != true)
                    const Text(
                      'La cuenta debe verificar su correo antes de recibir permisos.',
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonalIcon(
                        onPressed: saving
                            ? null
                            : () => changeAccess(
                                grant: result['administrator'] != true,
                              ),
                        icon: Icon(
                          result['administrator'] == true
                              ? Icons.person_remove_outlined
                              : Icons.admin_panel_settings_outlined,
                        ),
                        label: Text(
                          result['administrator'] == true
                              ? 'Quitar permisos'
                              : 'Añadir Administrador',
                        ),
                      ),
                    ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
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
              child: Text('No hay más administradores para mostrar.'),
            ),
          ),
        for (final admin in administrators)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.admin_panel_settings_outlined),
              ),
              title: Text(
                (admin['displayName'] as String?)?.trim().isNotEmpty == true
                    ? admin['displayName'] as String
                    : admin['email'] as String? ?? 'Administrador',
              ),
              subtitle: Text(
                '${admin['email'] ?? ''}${admin['owner'] == true ? ' · Propietario' : ''}',
              ),
              trailing: admin['owner'] == true
                  ? const Icon(Icons.lock_outline)
                  : Text('Administrador'),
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
