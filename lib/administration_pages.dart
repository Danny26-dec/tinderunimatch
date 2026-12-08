import 'dart:typed_data';

import 'profile_preview.dart';
import 'match_visuals.dart';

import 'dart:math';

import 'package:flutter/material.dart';

import 'backend.dart';

typedef AdministrationRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);

String administrationDate(dynamic value) {
  DateTime? d;
  if (value is String) d = DateTime.tryParse(value);
  if (value is Map) {
    final n = value['_seconds'] ?? value['seconds'];
    if (n is num) {
      d = DateTime.fromMillisecondsSinceEpoch(n.toInt() * 1000, isUtc: true);
    }
  }
  if (d == null) return 'Fecha no disponible';
  final p = d.toUtc().subtract(const Duration(hours: 4));
  String two(int x) => x.toString().padLeft(2, '0');
  return '${two(p.day)}/${two(p.month)}/${p.year} · ${two(p.hour)}:${two(p.minute)}';
}

const accountStateLabels = {
  'active': 'Activa',
  'suspended': 'Suspendida',
  'blocked': 'Bloqueada administrativamente',
};
String accountVerificationLabel(dynamic value) =>
    const {
      'approved': 'Aprobado',
      'pending': 'Pendiente',
      'rejected': 'Rechazado',
      'not_submitted': 'Sin enviar',
    }[value] ??
    'Sin enviar';

class AdministrationDashboard extends StatefulWidget {
  const AdministrationDashboard({super.key, this.request = Backend.call});
  final AdministrationRequest request;
  @override
  State<AdministrationDashboard> createState() => _DashboardState();
}

class _DashboardState extends State<AdministrationDashboard> {
  Map<String, dynamic>? data;
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final r = await widget.request('/admin/dashboard', {});
      if (mounted) setState(() => data = r);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'Panel general',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          TextButton.icon(
            onPressed: busy ? null : load,
            icon: const Icon(Icons.refresh),
            label: const Text('Actualizar'),
          ),
        ],
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!),
      if (data != null) ...[
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in {
              'users': 'Usuarios registrados',
              'visibleProfiles': 'Perfiles visibles',
              'matches': 'Matches históricos',
              'activeMatches': 'Matches activos',
              'pendingVerifications': 'Verificaciones pendientes',
              'pendingReports': 'Denuncias pendientes',
              'suspended': 'Suspendidos',
              'blocked': 'Bloqueados administrativos',
            }.entries)
              SizedBox(
                width: 175,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${data!['counts'][e.key]}',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        Text(e.value),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            'Actualizado: ${administrationDate(data!['updatedAt'])}\nAmerica/La_Paz · ${data!['source']}',
          ),
        ),
        Text(
          'Actividad reciente del equipo',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if ((data!['activity'] as List).isEmpty)
          const Text('No hay actividad registrada.'),
        for (final row in data!['activity'])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history),
            title: Text(_activityName(row['action'])),
            subtitle: Text(
              'Responsable: ${row['actorLabel'] ?? row['actorUid']}',
            ),
            trailing: Text(
              administrationDate(row['timestamp']),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
      ],
    ],
  );
}

String _activityName(dynamic action) =>
    const {
      'profile_saved': 'Perfil actualizado',
      'report_submitted': 'Denuncia registrada',
      'report_resolved': 'Denuncia resuelta',
      'account_suspend': 'Cuenta suspendida',
      'account_reactivate': 'Cuenta reactivada',
      'account_block': 'Bloqueo administrativo',
      'account_unblock': 'Bloqueo administrativo retirado',
      'account_restrictProfile': 'Perfil restringido',
      'account_restoreProfile': 'Restricción de perfil retirada',
      'verification_approved': 'Carnet aprobado',
      'verification_rejected': 'Carnet rechazado',
      'staff_granted': 'Equipo autorizado',
      'staff_revoked': 'Privilegios revocados',
    }[action] ??
    'Operación registrada';

class AdministrationUsers extends StatefulWidget {
  const AdministrationUsers({
    super.key,
    this.request = Backend.call,
    this.initialQuery = '',
    this.showSearch = true,
  });
  final bool showSearch;
  final String initialQuery;
  final AdministrationRequest request;
  @override
  State<AdministrationUsers> createState() => _UsersState();
}

class _UsersState extends State<AdministrationUsers> {
  final search = TextEditingController();
  List<dynamic> items = [];
  String status = 'all', university = '', city = '', zodiac = '';
  int? matchedCount;
  List<String> universities = [], cities = [];
  String? cursor, error;
  bool busy = true, indexing = false;
  @override
  void initState() {
    super.initState();
    search.text = widget.initialQuery;
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final r = await widget.request('/admin/users/list', {
        'query': search.text,
        'status': status,
        'university': university,
        'city': city,
        'zodiac': zodiac,
        if (more) 'cursor': cursor,
      });
      if (mounted) {
        setState(() {
          items = more ? [...items, ...r['items']] : r['items'];
          cursor = r['cursor'];
          indexing = r['indexing'] == true;
          matchedCount = r['matchedCount'];
          universities = List<String>.from(
            r['availableFilters']?['universities'] ?? [],
          );
          cities = List<String>.from(r['availableFilters']?['cities'] ?? []);
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> detail(Map row) async {
    try {
      final r = await widget.request('/admin/users/detail', {
        'uid': row['uid'],
      });
      if (!mounted) return;
      final changed = await showDialog<bool>(
        context: context,
        builder: (_) => _UserDetail(
          user: Map<String, dynamic>.from(r['user']),
          request: widget.request,
        ),
      );
      if (changed == true) await load();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Widget filter(
    String title,
    String value,
    List<String> values,
    ValueChanged<String> change,
  ) => DropdownMenu<String>(
    width: min(230.0, MediaQuery.sizeOf(context).width - 120),
    menuHeight: 280,
    key: ValueKey('$title:$value:${values.join("|")}'),
    label: Text(title),
    initialSelection: value,
    enabled: !busy,
    dropdownMenuEntries: [
      DropdownMenuEntry(value: '', label: 'Todas las opciones'),
      DropdownMenuEntry(value: '__missing__', label: 'Sin registrar'),
      for (final item in {
        ...values,
        if (value.isNotEmpty && value != '__missing__') value,
      })
        DropdownMenuEntry(value: item, label: item),
    ],
    onSelected: (v) {
      if (v == null) return;
      setState(() => change(v));
      load();
    },
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Usuarios', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      if (widget.showSearch)
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 280,
              child: TextField(
                controller: search,
                enabled: !busy,
                onSubmitted: (_) => load(),
                decoration: const InputDecoration(
                  labelText: 'Nombre, apellido o correo',
                  prefixIcon: Icon(Icons.search),
                  helperText: 'Nombre o apellido por inicio; correo exacto',
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: busy ? null : () => load(),
              icon: const Icon(Icons.search),
              label: const Text('Buscar'),
            ),
          ],
        ),
      const SizedBox(height: 12),
      MatchOptionWrap(
        children: [
          for (final e in {
            'all': 'Todos',
            'active': 'Activos',
            'suspended': 'Suspendidos',
            'blocked': 'Bloqueados administrativos',
          }.entries)
            ChoiceChip(
              label: Text(e.value),
              selected: status == e.key,
              onSelected: busy
                  ? null
                  : (_) {
                      setState(() => status = e.key);
                      load();
                    },
            ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            filter(
              'Universidad',
              university,
              universities,
              (v) => university = v,
            ),
            filter('Ciudad', city, cities, (v) => city = v),
            filter('Signo zodiacal', zodiac, const [
              'Aries',
              'Tauro',
              'Géminis',
              'Cáncer',
              'Leo',
              'Virgo',
              'Libra',
              'Escorpio',
              'Sagitario',
              'Capricornio',
              'Acuario',
              'Piscis',
            ], (v) => zodiac = v),
          ],
        ),
      ),
      if (matchedCount != null && !busy && error == null)
        Text(
          'Usuarios coincidentes: $matchedCount',
          style: Theme.of(context).textTheme.titleSmall,
        ),
      if (busy) const LinearProgressIndicator(),
      if (indexing)
        const Text('Preparando datos de búsqueda. Pulsa Buscar otra vez.'),
      if (error != null) Text(error!),
      if (!busy && error == null && items.isEmpty)
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text('No hay coincidencias en esta página.'),
        ),
      for (final row in items)
        Card(
          child: ListTile(
            title: Text(row['name']),
            subtitle: Text(
              '${row['email']}\n${accountStateLabels[row['status']] ?? 'Estado no disponible'}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: busy ? null : () => detail(row),
          ),
        ),
      if (cursor != null)
        TextButton(
          onPressed: busy ? null : () => load(more: true),
          child: const Text('Cargar más coincidencias'),
        ),
    ],
  );
}

class _UserDetail extends StatefulWidget {
  const _UserDetail({required this.user, required this.request});
  final AdministrationRequest request;
  final Map<String, dynamic> user;
  @override
  State<_UserDetail> createState() => _UserDetailState();
}

class _UserDetailState extends State<_UserDetail> {
  final reason = TextEditingController();
  bool busy = false;
  String? error, pendingId, pendingFingerprint;
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> action(String kind) async {
    if (busy) return;
    if (reason.text.trim().length < 3) {
      setState(() => error = 'Escribe un motivo de al menos tres caracteres.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final fingerprint = '$kind:${reason.text.trim()}';
    if (pendingFingerprint != fingerprint) {
      pendingFingerprint = fingerprint;
      pendingId = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    }
    try {
      await widget.request('/admin/users/action', {
        'uid': widget.user['uid'],
        'action': kind,
        'reason': reason.text,
        'requestId': pendingId,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(u['name']),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if ((u['photoIds'] as List? ?? []).isNotEmpty)
                  AdministrationProfilePhotos(user: u),
                Text(
                  '${u['email']}\n${accountStateLabels[u['status']] ?? ''}\n${u['age'] ?? '—'} años · ${u['career']} · Semestre ${u['semester'] ?? '—'}\n${u['city']}',
                ),
                const SizedBox(height: 12),
                Text(u['bio'] ?? ''),
                Text(
                  'Verificación: ${accountVerificationLabel(u['verificationStatus'])} · Perfil: ${u['moderationStatus'] == 'restricted' ? 'restringido' : 'habilitado'}',
                ),
                if (u['sanction'] != null)
                  Text(
                    'Última medida: ${u['sanction']['reason']}\nResponsable: ${u['sanction']['actorName']} · ${administrationDate(u['sanction']['at'])}',
                  ),
                const SizedBox(height: 16),
                TextField(
                  controller: reason,
                  enabled: !busy,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Motivo de la medida',
                  ),
                ),
                if (error != null) Text(error!),
                if (busy) const LinearProgressIndicator(),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (u['status'] == 'active')
                      OutlinedButton(
                        onPressed: busy ? null : () => action('suspend'),
                        child: const Text('Suspender'),
                      ),
                    if (u['status'] == 'suspended')
                      OutlinedButton(
                        onPressed: busy ? null : () => action('reactivate'),
                        child: const Text('Reactivar'),
                      ),
                    if (u['status'] != 'blocked')
                      OutlinedButton(
                        onPressed: busy ? null : () => action('block'),
                        child: const Text('Bloqueo administrativo'),
                      ),
                    if (u['status'] == 'blocked')
                      OutlinedButton(
                        onPressed: busy ? null : () => action('unblock'),
                        child: const Text('Retirar bloqueo'),
                      ),
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => action(
                              u['moderationStatus'] == 'restricted'
                                  ? 'restoreProfile'
                                  : 'restrictProfile',
                            ),
                      child: Text(
                        u['moderationStatus'] == 'restricted'
                            ? 'Restaurar perfil'
                            : 'Restringir perfil',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Reactivar o restaurar no publica el perfil automáticamente. El estudiante deberá activarlo voluntariamente.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class AdministrationProfilePhotos extends StatefulWidget {
  const AdministrationProfilePhotos({
    super.key,
    required this.user,
    this.image = Backend.image,
  });
  final Map<String, dynamic> user;
  final Future<Uint8List> Function(String, Map<String, dynamic>) image;
  @override
  State<AdministrationProfilePhotos> createState() =>
      _AdministrationProfilePhotosState();
}

class _AdministrationProfilePhotosState
    extends State<AdministrationProfilePhotos> {
  late Future<List<Map<String, dynamic>>> photos = load();
  Future<List<Map<String, dynamic>>> load() async {
    final result = <Map<String, dynamic>>[];
    for (final id in (widget.user['photoIds'] as List? ?? [])) {
      result.add({
        'id': id,
        'bytes': await widget.image('/admin/users/photo', {
          'uid': widget.user['uid'],
          'id': id,
        }),
      });
    }
    return result;
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: photos,
        builder: (context, s) {
          if (s.hasError) {
            return Column(
              children: [
                const Text(
                  'No se pudieron abrir las fotografías para revisión.',
                ),
                TextButton(
                  onPressed: () => setState(() => photos = load()),
                  child: const Text('Reintentar'),
                ),
              ],
            );
          }
          if (!s.hasData) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            );
          }
          return ProfilePhotoHeader(
            profile: {...widget.user, 'firstName': widget.user['name']},
            photos: s.data!,
          );
        },
      );
}

class AdministrationSearchBar extends StatefulWidget {
  const AdministrationSearchBar({
    super.key,
    required this.onSearch,
    this.enabled = true,
  });
  final ValueChanged<String> onSearch;
  final bool enabled;
  @override
  State<AdministrationSearchBar> createState() =>
      _AdministrationSearchBarState();
}

class _AdministrationSearchBarState extends State<AdministrationSearchBar> {
  final query = TextEditingController();
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  void submit() {
    if (widget.enabled) widget.onSearch(query.text.trim());
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const Key('admin-global-user-search'),
    controller: query,
    enabled: widget.enabled,
    onSubmitted: (_) => submit(),
    decoration: InputDecoration(
      labelText: 'Buscar usuarios',
      hintText: 'Nombre, apellido o correo',
      suffixIcon: IconButton(
        tooltip: 'Buscar usuarios',
        onPressed: widget.enabled ? submit : null,
        icon: const Icon(Icons.search),
      ),
      helperText: widget.enabled ? null : 'Requiere permiso Gestionar usuarios',
    ),
  );
}
