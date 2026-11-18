import 'package:flutter/material.dart';

import 'admin_stage2_widgets.dart';
import 'administration_pages.dart' show AdministrationProfilePhotos;
import 'chat_attachments.dart' show attachmentNonce, privateDownload;
import 'browser_media_stub.dart'
    if (dart.library.js_interop) 'browser_media_web.dart';

String adminAction(dynamic key) =>
    const {
      'university_created': 'Universidad agregada',
      'university_updated': 'Universidad corregida',
      'career_created': 'Carrera agregada',
      'career_updated': 'Carrera corregida',
      'category_created': 'Categoría agregada',
      'category_updated': 'Categoría corregida',
      'interest_created': 'Interés agregado',
      'interest_updated': 'Interés corregido',
      'verification_approved': 'Verificación aprobada',
      'verification_rejected': 'Verificación rechazada',
      'account_suspend': 'Cuenta suspendida',
      'account_suspended': 'Cuenta suspendida',
      'account_reactivate': 'Cuenta reactivada',
      'report_review': 'Denuncia en revisión',
      'report_warn': 'Advertencia registrada',
      'report_reject': 'Denuncia rechazada',
      'report_permanent': 'Suspensión permanente',
      'report_temporary': 'Suspensión temporal',
      'report_generated': 'Reporte generado',
      'report_exported_pdf': 'PDF exportado',
      'student_history_viewed': 'Historial consultado',
      'report_evidence_access': 'Evidencia consultada',
      'private_card_access_authorized': 'Documentación consultada',
      'profile_content_viewed': 'Fotografía consultada',
      'access_denied': 'Acceso denegado',
    }[key] ??
    itemValue(key).replaceAll('_', ' ');

String adminRowTitle(Map<String, dynamic> r) => itemValue(
  r['name'] ??
      (r['members'] == null ? null : people(r['members'])) ??
      (r['student'] as Map?)?['name'] ??
      r['label'] ??
      r['actor'],
);
String adminRowSummary(Map<String, dynamic> r) => [
  if (r['email'] != null) itemValue(r['email']),
  if (r['department'] != null) itemValue(r['department']),
  if (r['university'] != null) itemValue(r['university']),
  if (r['career'] != null) itemValue(r['career']),
  if (r['status'] != null) adminState(r['status']),
  if (r['action'] != null) adminAction(r['action']),
  if (r['reason'] != null && r['reason'] != '') itemValue(r['reason']),
  if (r['messages'] != null) "${r['messages']} mensajes",
  if (r['count'] != null) "${r['count']}",
  if (r['date'] != null) adminDate(r['date']),
].join(' · ');

List<Widget> conversationDetails(Map<String, dynamic> row) => [
  for (final student in adminRows(row['members']))
    ListTile(
      dense: true,
      title: Text(student['name']),
      subtitle: Text(
        "${itemValue(student['university'])} · ${itemValue(student['career'])}",
      ),
    ),
  Text("Match: ${adminDate(row['date'])}"),
  Text("Inicio de conversación: ${adminDate(row['start'])}"),
  Text("Última actividad: ${adminDate(row['last'])}"),
  Text("Total de mensajes: ${row['messages']}"),
  if ((row['messages'] as num) > 0)
    AdminBars([
      for (final p in adminRows(row['participation']))
        {
          'label': p['name'],
          'count': p['count'],
          'percent': 100 * (p['count'] as num) / (row['messages'] as num),
        },
    ]),
];

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key, required this.request});
  final AdminRequest request;
  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  late Future<Map<String, dynamic>> future = widget.request(
    '$adminPath/dashboard',
    {},
  );
  Future<void> showMetric(String key) => showDialog<void>(
    context: context,
    builder: (_) => _MetricDialog(metric: key, request: widget.request),
  );
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: future,
    builder: (context, s) {
      if (s.hasError) {
        return Column(
          children: [
            Text('${s.error}'),
            TextButton(
              onPressed: () => setState(
                () => future = widget.request('$adminPath/dashboard', {}),
              ),
              child: const Text('Reintentar'),
            ),
          ],
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      final data = s.data!,
          counts = data['counts'] as Map,
          charts = data['charts'] as Map;
      Widget indicator(String key, IconData icon) => SizedBox(
        width: 190,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: 19,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(metricLabels[key]!)),
                  ],
                ),
                Text(
                  "${counts[key]}",
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                TextButton(
                  onPressed: () => showMetric(key),
                  child: const Text('Ver estadísticas'),
                ),
              ],
            ),
          ),
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              indicator('students', Icons.people_outline),
              indicator('universities', Icons.school_outlined),
              indicator('careers', Icons.menu_book_outlined),
              indicator('departments', Icons.place_outlined),
              indicator('gender', Icons.group_outlined),
              indicator('ages', Icons.cake_outlined),
              indicator('like', Icons.favorite_outline),
              indicator('pass', Icons.close),
              indicator('matches', Icons.favorite),
              indicator('messages', Icons.chat_bubble_outline),
              indicator('categories', Icons.category_outlined),
              indicator('interests', Icons.interests_outlined),
              indicator('verifications', Icons.verified_user_outlined),
              indicator('complaints', Icons.flag_outlined),
            ],
          ),
          const SizedBox(height: 16),
          Text('Rankings', style: Theme.of(context).textTheme.titleLarge),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in [
                'matchRanking',
                'messageRanking',
                'universities',
                'careers',
                'departments',
                'categories',
                'interests',
                'matches',
              ])
                SizedBox(
                  width: 310,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            metricLabels[key]!,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          AdminBars(adminRows(charts[key]).take(5).toList()),
                          TextButton(
                            onPressed: () => showMetric(key),
                            child: const Text('Ver estadísticas'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: indicator('sanctions', Icons.person_off_outlined),
          ),
          const SizedBox(height: 16),
          Text(
            'Actividad del equipo',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (adminRows(data['activity']).isEmpty)
            const Text('Sin actividades registradas.'),
          for (final row in adminRows(data['activity']))
            Card(
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.history),
                title: Text(itemValue(row['actor'])),
                subtitle: Text(adminRowSummary(row)),
              ),
            ),
        ],
      );
    },
  );
}

class _MetricDialog extends StatefulWidget {
  const _MetricDialog({required this.metric, required this.request});
  final String metric;
  final AdminRequest request;
  @override
  State<_MetricDialog> createState() => _MetricDialogState();
}

class _MetricDialogState extends State<_MetricDialog> {
  String from = '', to = '';
  late Future<Map<String, dynamic>> future = widget.request(
    '$adminPath/dashboard',
    {},
  );
  void search() => setState(
    () => future = widget.request('$adminPath/dashboard', {
      'from': from,
      'to': to,
    }),
  );
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(metricLabels[widget.metric]!),
    content: SizedBox(
      width: 530,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AdminDateFilter('Desde', from, (v) => setState(() => from = v)),
                AdminDateFilter('Hasta', to, (v) => setState(() => to = v)),
                OutlinedButton(
                  onPressed: () {
                    from = '';
                    to = '';
                    search();
                  },
                  child: const Text('Limpiar'),
                ),
                FilledButton(onPressed: search, child: const Text('Buscar')),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<Map<String, dynamic>>(
              future: future,
              builder: (context, s) {
                if (s.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (s.hasError) return Text('${s.error}');
                final data = s.data!,
                    rows = adminRows(data['charts'][widget.metric]);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text("Total: ${data['counts'][widget.metric]}"),
                    AdminBars(rows),
                    if (rows.isNotEmpty)
                      DataTable(
                        columns: const [
                          DataColumn(label: Text('Grupo')),
                          DataColumn(label: Text('Cantidad'), numeric: true),
                          DataColumn(label: Text('%'), numeric: true),
                        ],
                        rows: [
                          for (final r in rows)
                            DataRow(
                              cells: [
                                DataCell(Text(itemValue(r['label']))),
                                DataCell(Text(itemValue(r['count']))),
                                DataCell(
                                  Text(
                                    (r['percent'] as num).toStringAsFixed(1),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cerrar'),
      ),
    ],
  );
}

class AdminSearchPage extends StatefulWidget {
  const AdminSearchPage({
    super.key,
    required this.kind,
    required this.request,
    required this.catalog,
    this.initialQuery = '',
    this.matchOverview = true,
  });
  final String kind, initialQuery;
  final AdminRequest request;
  final Map<String, dynamic> catalog;
  final bool matchOverview;
  @override
  State<AdminSearchPage> createState() => _AdminSearchPageState();
}

class _AdminSearchPageState extends State<AdminSearchPage> {
  late final search = TextEditingController(text: widget.initialQuery);
  final filters = <String, String>{};
  Map<String, dynamic> applied = {}, result = {};
  List<Map<String, dynamic>> rows = [];
  bool busy = false;
  String? error;
  bool get users => widget.kind == 'students';
  bool get chats => ['matches', 'conversations'].contains(widget.kind);
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void change(String key, String value) => setState(() {
    filters[key] = value;
    if (key == 'departmentId') filters.remove('universityId');
    if (key == 'departmentId' || key == 'universityId') {
      filters.remove('careerId');
    }
  });
  Future<void> load({bool more = false}) async {
    if (busy) return;
    final input = more
        ? {...applied, 'offset': result['next']}
        : {...filters, 'query': search.text, 'type': widget.kind};
    setState(() {
      busy = true;
      error = null;
      if (!more) {
        rows = [];
        result = {};
        applied = input;
      }
    });
    try {
      final response = await widget.request(
        '$adminPath/${users ? 'students' : 'interactions'}',
        input,
      );
      if (mounted) {
        setState(() {
          result = response;
          rows = [if (more) ...rows, ...adminRows(response['items'])];
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> detail(Map<String, dynamic> row) async {
    if (users) {
      final changed = await showDialog<bool>(
        context: context,
        builder: (_) =>
            AdminStudentDialog(id: row['id'], request: widget.request),
      );
      if (changed == true && mounted) await load();
      return;
    }
    await adminDialog<void>(
      context,
      metricLabels[widget.kind]!,
      chats
          ? conversationDetails(row)
          : [
              Text(
                widget.kind == 'like'
                    ? 'Like enviado por → recibido por'
                    : 'Pass realizado por → perfil descartado',
              ),
              for (final student in adminRows(row['members']))
                ListTile(
                  dense: true,
                  title: Text(student['name']),
                  subtitle: Text(itemValue(student['email'])),
                ),
              Text(adminDate(row['date'])),
              if (row['sent'] != null)
                Text(
                  "Likes enviados por ${adminRows(row['members']).first['name']}: ${row['sent']}",
                ),
              if (row['received'] != null)
                Text(
                  "Likes recibidos por ${adminRows(row['members']).last['name']}: ${row['received']}",
                ),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final overview = result['overview'] as Map? ?? {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        SizedBox(
          width: 350,
          child: TextField(
            controller: search,
            enabled: !busy,
            onSubmitted: (_) => load(),
            decoration: const InputDecoration(
              labelText: 'Nombre, apellido o correo',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(height: 10),
        AdminFilters(
          catalog: widget.catalog,
          values: filters,
          change: change,
          department: users,
          academic: true,
          studentStatus: users,
          period: !users,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () {
                      filters.clear();
                      search.clear();
                      load();
                    },
              child: const Text('Limpiar'),
            ),
            FilledButton(
              onPressed: busy ? null : () => load(),
              child: const Text('Buscar'),
            ),
          ],
        ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) Text(error!),
        if (chats && widget.matchOverview && overview.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const {
                'matches': 'Total de Matches',
                'withConversation': 'Matches con conversación',
                'withoutConversation': 'Matches sin conversación',
                'messages': 'Total de mensajes',
                'average': 'Promedio por conversación',
                'percentage': 'Matches con conversación (%)',
              }.entries)
                Chip(
                  label: Text(
                    "${entry.value}: ${['average', 'percentage'].contains(entry.key) ? (overview[entry.key] as num).toStringAsFixed(1) : overview[entry.key]}",
                  ),
                ),
            ],
          ),
        ],
        if (result['total'] != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text("Resultados: ${result['total']}"),
          ),
        if (!busy && error == null && rows.isEmpty)
          const Text('Sin coincidencias.'),
        for (final row in rows)
          Card(
            child: ListTile(
              title: Text(adminRowTitle(row)),
              subtitle: Text(adminRowSummary(row)),
              trailing: IconButton(
                tooltip: 'Ver detalle',
                icon: const Icon(Icons.visibility_outlined),
                onPressed: () => detail(row),
              ),
            ),
          ),
        if (result['next'] != null)
          TextButton(
            onPressed: busy ? null : () => load(more: true),
            child: const Text('Cargar más'),
          ),
      ],
    );
  }
}

class AdminStudentDialog extends StatefulWidget {
  const AdminStudentDialog({
    super.key,
    required this.id,
    required this.request,
  });
  final String id;
  final AdminRequest request;
  @override
  State<AdminStudentDialog> createState() => _AdminStudentDialogState();
}

class _AdminStudentDialogState extends State<AdminStudentDialog> {
  late final future = Future.wait([
    widget.request('$adminPath/detail', {'uid': widget.id}),
    widget.request('/admin/users/detail', {'uid': widget.id}),
  ]);
  Future<void> act(String status) async {
    final suspended = status == 'suspended',
        title = suspended ? 'Reactivar cuenta' : 'Suspender cuenta';
    final nonce = attachmentNonce();
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdminEditDialog(
        title: title,
        fields: const {'reason': 'Motivo obligatorio'},
        confirm: 'Confirmar',
        save: (values) async {
          await widget.request('/admin/users/action', {
            'uid': widget.id,
            'action': suspended ? 'reactivate' : 'suspend',
            'reason': values['reason'],
            'requestId': nonce,
          });
        },
      ),
    );
    if (changed == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, s) {
      final data = s.data?.first ?? {},
          u = s.data?.last['user'] as Map? ?? {},
          student = data['student'] as Map? ?? {};
      final votes = adminRows(data['votes']),
          matches = adminRows(data['matches']),
          complaints = adminRows(data['complaints']),
          logins = adminRows(data['logins']);
      final likes = votes.where((r) => r['kind'] == 'like').toList();
      final sent = likes
          .where((r) => adminRows(r['members']).first['id'] == widget.id)
          .length;
      final received = likes.length - sent;
      final pass = votes
          .where(
            (r) =>
                r['kind'] == 'pass' &&
                adminRows(r['members']).first['id'] == widget.id,
          )
          .length;
      final messages = matches.fold<int>(
        0,
        (n, r) => n + (r['messages'] as int),
      );
      final messageSent = matches.fold<int>(
        0,
        (n, r) =>
            n +
            adminRows(r['participation'])
                .where((p) => p['id'] == widget.id)
                .fold<int>(0, (total, p) => total + (p['count'] as int)),
      );
      final canAct =
          u.isNotEmpty &&
          u['protected'] != true &&
          ['active', 'suspended'].contains(u['status']);
      return AlertDialog(
        title: Text(student['name'] ?? 'Estudiante'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (s.hasError)
                  Text('${s.error}')
                else if (!s.hasData)
                  const LinearProgressIndicator()
                else ...[
                  if ((u['photoIds'] as List? ?? []).isNotEmpty)
                    AdministrationProfilePhotos(
                      user: Map<String, dynamic>.from(u),
                    ),
                  for (final e in {
                    'Correo': student['email'],
                    'Edad': student['age'],
                    'Género': student['gender'],
                    'Departamento': student['department'],
                    'Universidad': student['university'],
                    'Carrera': student['career'],
                    'Semestre': u['semester'],
                    'Biografía': u['bio'],
                    'Estado': adminState(student['status']),
                    'Registro': adminDate(student['date']),
                    'Verificación': adminState(u['verificationStatus']),
                    'Categorías': student['categories'],
                    'Intereses': student['interests'],
                  }.entries)
                    Text('${e.key}: ${itemValue(e.value)}'),
                  ExpansionTile(
                    title: const Text('Preferencias'),
                    children: [
                      for (final e in const {
                        'hobbies': 'Hobbies',
                        'intentions': 'Intenciones',
                        'careers': 'Carreras de interés',
                        'gender': 'Género',
                        'minAge': 'Edad mínima',
                        'maxAge': 'Edad máxima',
                        'zodiacSigns': 'Signos',
                      }.entries)
                        ListTile(
                          dense: true,
                          title: Text(e.value),
                          subtitle: Text(
                            itemValue(student['preferences']?[e.key]),
                          ),
                        ),
                    ],
                  ),
                  ExpansionTile(
                    title: const Text('Interacciones'),
                    subtitle: Text(
                      'Likes enviados: $sent · Recibidos: $received · Pass: $pass',
                    ),
                    children: [
                      if (sent + pass > 0)
                        Text(
                          'Likes de las acciones enviadas: ${(100 * sent / (sent + pass)).toStringAsFixed(1)} %',
                        ),
                      for (final row in votes)
                        ListTile(
                          dense: true,
                          title: Text(
                            "${row['kind']} · ${people(row['members'])}",
                          ),
                          subtitle: Text(adminDate(row['date'])),
                        ),
                    ],
                  ),
                  ExpansionTile(
                    title: const Text('Matches y conversaciones'),
                    subtitle: Text(
                      '${matches.length} Matches · $messageSent mensajes enviados · ${messages - messageSent} recibidos',
                    ),
                    children: [
                      for (final row in matches)
                        ExpansionTile(
                          title: Text(people(row['members'])),
                          subtitle: Text(adminDate(row['date'])),
                          children: conversationDetails(row),
                        ),
                    ],
                  ),
                  ExpansionTile(
                    title: const Text('Denuncias y sanciones'),
                    subtitle: Text(
                      '${complaints.length} denuncias relacionadas',
                    ),
                    children: [
                      if (u['sanction'] case Map sanction)
                        ListTile(
                          title: Text(itemValue(sanction['reason'])),
                          subtitle: Text(adminDate(sanction['at'])),
                        ),
                      for (final row in complaints)
                        ListTile(
                          dense: true,
                          title: Text(adminRowTitle(row)),
                          subtitle: Text(
                            [
                              adminRows(row['members']).first['id'] == widget.id
                                  ? 'Realizada'
                                  : 'Recibida',
                              adminRowSummary(row),
                              itemValue(row['decision']),
                            ].join(' · '),
                          ),
                        ),
                    ],
                  ),
                  ExpansionTile(
                    title: const Text('Historial de accesos'),
                    subtitle: Text(
                      logins.isEmpty
                          ? 'Sin accesos registrados'
                          : 'Último acceso: ${adminDate(logins.first['date'])}',
                    ),
                    children: [
                      for (final login in logins)
                        ListTile(
                          dense: true,
                          title: Text(adminDate(login['date'])),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          if (canAct)
            FilledButton.tonal(
              onPressed: () => act(u['status']),
              child: Text(
                u['status'] == 'suspended' ? 'Reactivar' : 'Suspender',
              ),
            ),
        ],
      );
    },
  );
}

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({
    super.key,
    required this.request,
    required this.catalog,
  });
  final AdminRequest request;
  final Map<String, dynamic> catalog;
  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  final values = <String, String>{};
  String type = 'general';
  Map<String, dynamic>? preview;
  Map<String, String>? applied;
  bool busy = false;
  String? error;
  void change(String key, String v) => setState(() {
    values[key] = v;
    if (key == 'departmentId') values.remove('universityId');
    if (key == 'departmentId' || key == 'universityId') {
      values.remove('careerId');
    }
    if (key == 'categoryId') values.remove('interestId');
    preview = null;
    applied = null;
    error = null;
  });
  Future<void> run({required bool download}) async {
    final input = download ? applied! : {...values, 'type': type};
    setState(() {
      busy = true;
      error = null;
      if (!download) {
        preview = null;
        applied = null;
      }
    });
    try {
      if (download) {
        final bytes = await privateDownload('$adminPath/pdf', input);
        await downloadAttachment(
          bytes,
          'MatchU_${input['type']}.pdf',
          'application/pdf',
        );
      } else {
        final response = await widget.request('$adminPath/preview', input);
        if (mounted) {
          setState(() {
            preview = response;
            applied = input;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = preview,
        charts = data?['charts'] as Map? ?? {},
        counts = data?['counts'] as Map? ?? {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminSelect('Tipo de reporte', type, metricLabels, (v) {
                if (v.isNotEmpty) {
                  setState(() {
                    type = v;
                    values.remove('status');
                    preview = null;
                    applied = null;
                  });
                }
              }, width: 315),
              const SizedBox(height: 10),
              AdminFilters(
                catalog: widget.catalog,
                values: values,
                change: change,
                department: true,
                academic: true,
                studentStatus: true,
                states: switch (type) {
                  'verifications' => const {
                    'pending': 'Pendiente',
                    'approved': 'Aprobada',
                    'rejected': 'Rechazada',
                  },
                  'complaints' => const {
                    'pending': 'Pendiente',
                    'in_review': 'En revisión',
                    'resolved': 'Resuelta',
                    'rejected': 'Rechazada',
                  },
                  'sanctions' => const {
                    'suspended': 'Suspendida',
                    'blocked': 'Bloqueada',
                  },
                  _ => studentStates,
                },
                demographics: true,
                interests: true,
                period: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      values.clear();
                      type = 'general';
                      preview = null;
                      applied = null;
                      error = null;
                    }),
              child: const Text('Limpiar'),
            ),
            FilledButton(
              onPressed: busy ? null : () => run(download: false),
              child: const Text('Buscar'),
            ),
            FilledButton.tonalIcon(
              onPressed: busy || applied == null
                  ? null
                  : () => run(download: true),
              icon: const Icon(Icons.download),
              label: const Text('Exportar PDF'),
            ),
          ],
        ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) Text(error!),
        if (data != null) ...[
          const SizedBox(height: 14),
          Text('Vista previa', style: Theme.of(context).textTheme.titleLarge),
          Text(data['title'], style: Theme.of(context).textTheme.titleMedium),
          Text(
            "${itemValue(data['filters'])} · ${adminDate(data['date'])} · ${data['actor']}",
          ),
          for (final e in counts.entries)
            Text('${metricLabels[e.key]}: ${e.value}'),
          for (final e in charts.entries)
            ExpansionTile(
              title: Text(metricLabels[e.key] ?? e.key),
              children: [AdminBars(adminRows(e.value))],
            ),
          for (final section in (data['sections'] as Map? ?? {}).entries)
            if (adminRows(section.value).isNotEmpty)
              ExpansionTile(
                title: Text(
                  'Registros de ${(metricLabels[section.key] ?? section.key).toString().toLowerCase()}',
                ),
                children: [
                  for (final row in adminRows(section.value))
                    ListTile(
                      dense: true,
                      title: Text(adminRowTitle(row)),
                      subtitle: Text(adminRowSummary(row)),
                    ),
                ],
              ),
          for (final r in adminRows(data['items']))
            ListTile(
              title: Text(adminRowTitle(r)),
              subtitle: Text(
                [
                  adminRowSummary(r),
                  if (r['age'] != null) "${r['age']} años",
                  if (r['gender'] != null) itemValue(r['gender']),
                  if (r['categories'] != null) itemValue(r['categories']),
                  if (r['interests'] != null) itemValue(r['interests']),
                ].where((v) => v.isNotEmpty).join(' · '),
              ),
            ),
          if ((data['total'] as int? ?? 0) > 100)
            const Text(
              'La vista previa muestra los primeros 100 resultados. El PDF incluye todos.',
            ),
        ],
      ],
    );
  }
}
