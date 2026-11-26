import 'package:flutter/material.dart';

import 'backend.dart';
import 'match_visuals.dart';

typedef SocialSettingsRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);

class NotificationPreferencesPage extends StatefulWidget {
  const NotificationPreferencesPage({super.key, this.request = Backend.call});
  final SocialSettingsRequest request;
  @override
  State<NotificationPreferencesPage> createState() =>
      _NotificationPreferencesState();
}

class _NotificationPreferencesState extends State<NotificationPreferencesPage> {
  Map<String, dynamic>? values;
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await widget.request('/social/notifications/get', {});
      if (mounted) {
        setState(() => values = Map<String, dynamic>.from(r['preferences']));
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy || values == null) return;
    setState(() => busy = true);
    try {
      await widget.request('/social/notifications/save', values!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferencias guardadas.')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Preferencias de notificaciones')),
    body: MatchPageBackground(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (busy) const LinearProgressIndicator(),
              if (error != null) Text(error!),
              if (values == null && !busy)
                TextButton(onPressed: load, child: const Text('Reintentar')),
              if (values != null) ...[
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final entry in {
                        'match': 'Nuevos matches',
                        'message': 'Mensajes',
                        'superlike': 'Superlikes',
                      }.entries)
                        SwitchListTile(
                          title: Text(entry.value),
                          value: values![entry.key] == true,
                          onChanged: busy
                              ? null
                              : (v) => setState(() => values![entry.key] = v),
                        ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Los avisos de verificación y seguridad permanecen activos. Consulta y marca tus avisos desde la campana.',
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: busy ? null : save,
                    child: const Text('Guardar preferencias'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class BlockedAccountsPage extends StatefulWidget {
  const BlockedAccountsPage({super.key, this.request = Backend.call});
  final SocialSettingsRequest request;
  @override
  State<BlockedAccountsPage> createState() => _BlockedAccountsState();
}

class _BlockedAccountsState extends State<BlockedAccountsPage> {
  List<dynamic> items = [];
  String? cursor, error;
  bool busy = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool more = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final r = await widget.request(
        '/social/blocked/list',
        more ? {'cursor': cursor} : {},
      );
      if (mounted) {
        setState(() {
          items = more ? [...items, ...r['items']] : r['items'];
          cursor = r['cursor'];
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> unblock(Map row) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Desbloquear esta cuenta?'),
        content: const Text(
          'No se restaurará el match ni la conversación. El bloqueo de la otra persona, si existe, seguirá vigente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Desbloquear'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted || busy) return;
    setState(() => busy = true);
    try {
      await widget.request('/social/unblock', {'uid': row['uid']});
      await load();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cuentas bloqueadas')),
    body: MatchPageBackground(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (busy) const LinearProgressIndicator(),
              if (error != null) ...[
                Text(error!),
                TextButton(
                  onPressed: () => load(),
                  child: const Text('Reintentar'),
                ),
              ],
              if (!busy && error == null && items.isEmpty)
                const Text('No tienes cuentas bloqueadas en esta página.'),
              for (final row in items)
                Card(
                  child: ListTile(
                    title: Text(row['name']),
                    trailing: TextButton(
                      onPressed: busy ? null : () => unblock(row),
                      child: const Text('Desbloquear'),
                    ),
                  ),
                ),
              if (cursor != null)
                TextButton(
                  onPressed: busy ? null : () => load(more: true),
                  child: const Text('Cargar más'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
