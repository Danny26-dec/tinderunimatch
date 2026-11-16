import 'insights_pages.dart';
import 'administration_pages.dart';
import 'reports_pages.dart';
import 'match_visuals.dart';

import 'package:flutter/material.dart';

import 'backend.dart';
import 'category_list.dart';
import 'event_time.dart';
import 'card_review_dialog.dart';

String permissionLabel(dynamic value) =>
    const {
      'categories': 'Categorías',
      'verifications': 'Revisión de carnets',
      'team': 'Consultar equipo',
      'audit': 'Consultar auditoría',
      'security': 'Eventos de seguridad',
      'reports': 'Gestionar denuncias',
      'users': 'Gestionar usuarios y moderación',
      'dashboard': 'Consultar panel general',
      'operationalReports': 'Generar reportes operativos',
    }[value] ??
    'Permiso de equipo';
String eventLabel(dynamic value) =>
    const {
      'profile_saved': 'Perfil actualizado',
      'staff_granted': 'Acceso del equipo autorizado',
      'staff_revoked': 'Privilegios y sesiones revocados',
      'categories_seeded': 'Categorías iniciales configuradas',
      'official_categories_seeded': 'Categorías oficiales configuradas',
      'category_saved': 'Categoría actualizada',
      'photo_uploaded': 'Fotografía guardada',
      'card_submitted': 'Carnet enviado para revisión',
      'verification_approved': 'Carnet aprobado',
      'verification_rejected': 'Carnet rechazado',
      'private_card_access_authorized': 'Acceso autorizado al carnet privado',
      'login_verified': 'Inicio de sesión verificado',
      'logout_requested': 'Cierre de sesión solicitado',
      'access_denied': 'Acceso rechazado',
      'report_submitted': 'Denuncia recibida',
      'report_review_started': 'Revisión de denuncia iniciada',
      'report_resolved': 'Denuncia resuelta',
      'report_generated': 'Informe generado',
      'report_exported_pdf': 'Informe PDF exportado',
      'report_evidence_access': 'Evidencia privada de denuncia consultada',
    }[value] ??
    'Actividad registrada';
String verificationLabel(dynamic value) =>
    const {
      'pending': 'Pendiente',
      'approved': 'Aprobado',
      'rejected': 'Rechazado',
    }[value] ??
    'Estado no disponible';

const adminModules = [
  'Panel general',
  'Usuarios',
  'Denuncias',
  'Verificaciones',
  'Categorías',
  'Eventos de seguridad',
  'Equipo y auditoría',
  'Reportes',
];

class AdminPanel extends StatefulWidget {
  const AdminPanel({
    super.key,
    required this.superadmin,
    this.permissions = const {},
    this.request = Backend.call,
  });
  final AdministrationRequest request;
  final bool superadmin;
  final Set<String> permissions;
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  String selected = 'Equipo y auditoría', message = '';
  String userQuery = '';
  int searchVersion = 0;
  bool busy = false, failed = false;
  List<dynamic> rows = [];
  String status = 'pending', type = 'career', role = 'administrador';
  String? cursor;
  bool audit = false;
  final email = TextEditingController(), label = TextEditingController();
  final granted = <String>{};
  bool has(String permission) =>
      widget.superadmin || widget.permissions.contains(permission);
  bool moduleAllowed(String module) => switch (module) {
    'Verificaciones' => has('verifications'),
    'Denuncias' => has('reports'),
    'Usuarios' => has('users'),
    'Panel general' => has('dashboard'),
    'Reportes' => has('operationalReports'),
    'Reportes avanzados' ||
    'Estadísticas y gráficos' ||
    'Informes PDF' => widget.superadmin,
    'Categorías' => has('categories'),
    'Eventos de seguridad' => has('security'),
    'Equipo y auditoría' => has('team') || has('audit'),
    _ => true,
  };
  @override
  void initState() {
    super.initState();
    if (!has('team') && !has('audit')) {
      selected = has('users')
          ? 'Usuarios'
          : has('reports')
          ? 'Denuncias'
          : has('verifications')
          ? 'Verificaciones'
          : has('categories')
          ? 'Categorías'
          : has('security')
          ? 'Eventos de seguridad'
          : 'Panel general';
    } else {
      audit = !has('team');
    }
    load();
  }

  @override
  void dispose() {
    email.dispose();
    label.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() task) async {
    setState(() {
      busy = true;
      failed = false;
      message = '';
    });
    try {
      await task();
    } catch (e) {
      if (mounted) {
        setState(() {
          message = '$e';
          failed = true;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load({bool more = false}) async {
    final requestedModule = selected;
    if (!more && mounted) {
      setState(() {
        rows = [];
        cursor = null;
      });
    }
    await run(() async {
      Map<String, dynamic> result = {};
      if (requestedModule == 'Equipo y auditoría') {
        result = await widget.request(
          audit ? '/audit/list' : '/staff/list',
          more ? {'cursor': cursor} : {},
        );
      }
      if (selected == 'Eventos de seguridad') {
        result = await Backend.call(
          '/security/list',
          more ? {'cursor': cursor} : {},
        );
      }
      if (selected == 'Verificaciones') {
        result = await Backend.call('/verifications/list', {
          'status': status,
          if (more) 'cursor': cursor,
        });
      }
      if (mounted && selected == requestedModule) {
        setState(() {
          rows = more ? [...rows, ...?result['items']] : result['items'] ?? [];
          cursor = result['cursor']?.toString();
          message = result['coverage'] ?? '';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final modules = [...adminModules];
    if (widget.superadmin) {
      modules[7] = 'Reportes avanzados';
      modules.addAll(['Estadísticas y gráficos', 'Informes PDF']);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AdministrationSearchBar(
              enabled: has('users'),
              onSearch: (query) {
                setState(() {
                  userQuery = query;
                  searchVersion++;
                  selected = 'Usuarios';
                  rows = [];
                  message = '';
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        CompactDropdown<String>(
          initialValue: selected,
          items: modules
              .map(
                (m) => DropdownMenuItem(
                  value: m,
                  enabled: moduleAllowed(m),
                  child: Text(m),
                ),
              )
              .toList(),
          onChanged: (v) {
            setState(() {
              selected = v!;
              rows = [];
              cursor = null;
              message = '';
            });
            load();
          },
        ),
        const SizedBox(height: 16),
        if (busy) const LinearProgressIndicator(),
        if (![
          'Panel general',
          'Usuarios',
          'Denuncias',
          'Verificaciones',
          'Categorías',
          'Eventos de seguridad',
          'Equipo y auditoría',
          'Reportes',
          'Reportes avanzados',
          'Estadísticas y gráficos',
          'Informes PDF',
        ].contains(selected))
          const Text('Este módulo estará disponible en una próxima etapa.'),
        if (selected == 'Panel general')
          AdministrationDashboard(request: widget.request),
        if (selected == 'Usuarios')
          AdministrationUsers(
            key: ValueKey(searchVersion),
            initialQuery: userQuery,
            showSearch: false,
            request: widget.request,
          ),
        if (selected == 'Reportes')
          GeneratedReportsPage(advanced: false, request: widget.request),
        if (selected == 'Reportes avanzados')
          GeneratedReportsPage(advanced: true, request: widget.request),
        if (selected == 'Informes PDF')
          GeneratedReportsPage(
            advanced: true,
            pdfOnly: true,
            request: widget.request,
          ),
        if (selected == 'Estadísticas y gráficos')
          StatisticsPage(request: widget.request),
        if (selected == 'Denuncias') const ReportsPanel(),
        if (selected == 'Equipo y auditoría') ...[
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: const Text('Equipo'),
                enabled: has('team'),
              ),
              ButtonSegment(
                value: true,
                label: const Text('Auditoría'),
                enabled: has('audit'),
              ),
            ],
            selected: {audit},
            onSelectionChanged: (v) {
              setState(() => audit = v.first);
              load();
            },
          ),
          if (!audit && widget.superadmin) ...[
            TextField(
              controller: email,
              decoration: const InputDecoration(
                labelText: 'Correo verificado del integrante',
              ),
            ),
            CompactDropdown<String>(
              initialValue: role,
              items: [
                'administrador',
                'superadministrador',
              ].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (v) => setState(() => role = v!),
            ),
            ...[
              'categories',
              'verifications',
              'team',
              'audit',
              'security',
              'reports',
              'users',
              'dashboard',
              'operationalReports',
            ].map(
              (p) => CheckboxListTile(
                title: Text(
                  {
                    'categories': 'Categorías',
                    'verifications': 'Revisión de carnets',
                    'team': 'Consultar equipo',
                    'audit': 'Consultar auditoría',
                    'security': 'Eventos de seguridad',
                    'reports': 'Gestionar denuncias',
                    'users': 'Gestionar usuarios y moderación',
                    'dashboard': 'Consultar panel general',
                  }[p]!,
                ),
                value: granted.contains(p),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    granted.add(p);
                  } else {
                    granted.remove(p);
                  }
                }),
              ),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      await Backend.call('/staff/grant', {
                        'email': email.text,
                        'role': role,
                        'permissions': granted.toList(),
                      });
                      if (mounted) {
                        setState(
                          () => message = 'Acceso autorizado. El integrante debe iniciar sesión nuevamente.',
                        );
                      }
                    }),
              child: const Text('Autorizar integrante existente'),
            ),
          ],
        ],
        if (selected == 'Verificaciones') ...[
          CompactDropdown<String>(
            initialValue: status,
            items: const [
              DropdownMenuItem(value: 'pending', child: Text('Pendientes')),
              DropdownMenuItem(value: 'approved', child: Text('Aprobadas')),
              DropdownMenuItem(value: 'rejected', child: Text('Rechazadas')),
            ],
            onChanged: (v) {
              setState(() => status = v!);
              load();
            },
          ),
          const Text(
            'Abre la evidencia privada para aprobar o rechazar. Se requiere poder revisar la imagen y un permiso vigente.',
          ),
        ],
        if (selected == 'Categorías') ...[
          FilledButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    await Backend.call('/categories/seed');
                    if (mounted) {
                      setState(
                        () => message = 'Categorías iniciales configuradas sin reemplazar las existentes.',
                      );
                    }
                  }),
            child: const Text('Configurar categorías iniciales'),
          ),
          CompactDropdown<String>(
            initialValue: type,
            items: const [
              DropdownMenuItem(value: 'career', child: Text('Carreras')),
              DropdownMenuItem(value: 'interests', child: Text('Intereses')),
              DropdownMenuItem(value: 'hobbies', child: Text('Hobbies')),
              DropdownMenuItem(
                value: 'reportReason',
                child: Text('Motivos de denuncia'),
              ),
              DropdownMenuItem(value: 'intention', child: Text('Intenciones')),
            ],
            onChanged: (v) => setState(() => type = v!),
          ),
          TextField(
            controller: label,
            decoration: const InputDecoration(labelText: 'Nombre de categoría'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    await Backend.call('/categories/save', {
                      'type': type,
                      'label': label.text,
                      'enabled': true,
                    });
                    label.clear();
                    if (mounted) {
                      setState(() => message = 'Categoría guardada.');
                    }
                  }),
            child: const Text('Agregar categoría'),
          ),
          const Text(
            'Otros está protegido y aparece al final. La edición de categorías existentes se presenta en el listado.',
          ),
          CategoryList(type: type),
        ],
        if (selected != 'Categorías' &&
            [
              'Equipo y auditoría',
              'Verificaciones',
              'Eventos de seguridad',
            ].contains(selected)) ...[
          TextButton(
            onPressed: busy ? null : load,
            child: const Text('Actualizar'),
          ),
          if (rows.isEmpty && !busy && !failed)
            Text(
              selected == 'Verificaciones'
                  ? (status == 'pending'
                        ? 'No hay verificaciones pendientes.'
                        : status == 'approved'
                        ? 'No hay verificaciones aprobadas.'
                        : 'No hay verificaciones rechazadas.')
                  : 'No hay registros disponibles.',
            ),
          ...rows.map(
            (r) => Card(
              child: ListTile(
                title: Text(
                  selected == 'Verificaciones'
                      ? ((r['student'] as Map?)?['displayName'] ??
                            'Verificación de carnet')
                      : (r['email'] ?? eventLabel(r['action'])),
                ),
                onTap: selected == 'Verificaciones' && !busy
                    ? () async {
                        final decided = await showDialog<bool>(
                          context: context,
                          builder: (_) => CardReviewDialog(
                            id: r['id'],
                            pending: r['status'] == 'pending',
                            student: r['student'] == null
                                ? null
                                : Map<String, dynamic>.from(r['student']),
                          ),
                        );
                        if (decided == true && mounted) await load();
                      }
                    : null,
                subtitle: Text(
                  audit || selected == 'Eventos de seguridad'
                      ? 'Responsable: ${r['actorUid']}\nResultado: ${r['outcome'] == 'success' ? 'Correcto' : 'Denegado'}\nFecha: ${laPazTime(r['timestamp'])}'
                      : selected == 'Verificaciones'
                      ? 'Estado: ${verificationLabel(r['status'])}\nEnviado: ${laPazTime(r['createdAt'])}'
                      : 'Rol: ${r['role']} · ${r['active'] == true ? 'Activo' : 'Revocado'}\nPermisos: ${(r['permissions'] ?? []).map((p) => permissionLabel(p)).join(', ')}${r['owner'] == true ? '\nPropietaria protegida' : ''}',
                ),
                trailing:
                    !audit &&
                        selected == 'Equipo y auditoría' &&
                        widget.superadmin &&
                        r['owner'] != true
                    ? IconButton(
                        tooltip: 'Revocar acceso',
                        icon: const Icon(Icons.person_off_outlined),
                        onPressed: busy
                            ? null
                            : () => run(() async {
                                await Backend.call('/staff/revoke', {
                                  'email': r['email'],
                                });
                                if (mounted) {
                                  setState(
                                    () => message =
                                        'Privilegios y sesiones revocados.',
                                  );
                                }
                              }),
                      )
                    : null,
              ),
            ),
          ),
          if (cursor != null)
            TextButton(
              onPressed: busy ? null : () => load(more: true),
              child: const Text('Cargar más'),
            ),
        ],
        if (message.isNotEmpty) Text(message),
      ],
    );
  }
}
