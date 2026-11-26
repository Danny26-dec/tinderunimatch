import 'package:flutter/material.dart';

import 'dart:typed_data';

import 'admin_pdf_preview.dart'
    if (dart.library.js_interop) 'admin_pdf_preview_web.dart';

import 'admin_stage2_widgets.dart';
import 'admin_evolution_chart.dart';
import 'administration_pages.dart' show AdministrationProfilePhotos;
import 'backend.dart';
import 'match_theme.dart';
import 'chat_attachments.dart' show attachmentNonce, privateDownload;
import 'browser_media_stub.dart'
    if (dart.library.js_interop) 'browser_media_web.dart';

String adminRowTitle(Map<String, dynamic> r) => itemValue(
  r['name'] ??
      (r['members'] == null ? null : people(r['members'])) ??
      (r['student'] as Map?)?['name'] ??
      r['label'] ??
      r['actor'],
);
String adminRowSummary(Map<String, dynamic> r, {bool includeStatus = true}) => [
  if (r['email'] != null) itemValue(r['email']),
  if (r['department'] != null) itemValue(r['department']),
  if (r['university'] != null) itemValue(r['university']),
  if (r['career'] != null) itemValue(r['career']),
  if (includeStatus && r['status'] != null) adminState(r['status']),
  if (r['kind'] == 'like') interestStatus(r),
  if (const {'block', 'unblock', 'unmatch'}.contains(r['kind']))
    moderationLabel(r['kind']),
  if (r['action'] != null) itemValue(r['action']),
  if (r['reason'] != null && r['reason'] != '') itemValue(r['reason']),
  if (r['messages'] != null) "${r['messages']} mensajes",
  if (r['count'] != null) "${r['count']}",
  if (r['date'] != null) adminDate(r['date']),
].join(' · ');

String interestStatus(Map<String, dynamic> row) =>
    row['interestStatus'] == 'pending'
    ? 'Interés pendiente'
    : 'Interés enviado';

String moderationLabel(Object? kind) => switch (kind) {
  'block' => 'Bloqueo',
  'unblock' => 'Desbloqueo',
  _ => 'Eliminación de Match',
};

List<Widget> conversationDetails(Map<String, dynamic> row) => [
  for (final student in adminRows(row['members']))
    ListTile(
      dense: true,
      title: Text(student['name']),
      subtitle: Text(
        "${itemValue(student['university'])} · ${itemValue(student['career'])}",
      ),
    ),
  Text("Match confirmado el ${adminDate(row['date'])}"),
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
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final dark = theme.brightness == Brightness.dark;
      const primary = [
        ('students', Icons.people_outline, MatchColors.rose),
        ('universities', Icons.school_outlined, MatchColors.purple),
        ('matches', Icons.favorite_rounded, MatchColors.nightRose),
        (
          'verifications',
          Icons.verified_user_outlined,
          MatchColors.nightPurple,
        ),
      ];
      final detailed = [
        'careers',
        'departments',
        'gender',
        'ages',
        'like',
        if (counts.containsKey('pendingInterests')) 'pendingInterests',
        if (counts.containsKey('conversations')) 'conversations',
        'pass',
        'messages',
        'interests',
        'zodiac',
        'hobbies',
        'complaints',
        'sanctions',
      ];
      String label(String key) => switch (key) {
        'universities' => 'Universidades registradas',
        'careers' => 'Carreras registradas',
        'departments' => 'Departamentos registrados',
        _ => metricLabels[key]!,
      };
      Widget indicator(String key, IconData icon, Color accent) {
        final tint = Color.alphaBlend(
          accent.withValues(alpha: dark ? .20 : .13),
          colors.surface,
        );
        final iconFill = Color.alphaBlend(
          accent.withValues(alpha: .24),
          colors.surface,
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [tint, colors.surface],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accent.withValues(alpha: dark ? .5 : .24),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 13, 13, 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: iconFill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: Icon(
                          icon,
                          size: 21,
                          color: dark ? MatchColors.darkText : MatchColors.plum,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        itemValue(counts[key]),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(label(key), style: theme.textTheme.titleSmall),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    foregroundColor: colors.onSurface,
                  ),
                  onPressed: () => showMetric(key),
                  child: const Text('Ver estadísticas'),
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Resumen general', style: theme.textTheme.titleLarge),
          const SizedBox(height: 9),
          AdminGrid([
            for (final (key, icon, accent) in primary)
              indicator(key, icon, accent),
          ], minimumWidth: 142),
          const SizedBox(height: 9),
          AdminGrid([
            for (final key in detailed)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 8,
                  ),
                ),
                onPressed: () => showMetric(key),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label(key), style: theme.textTheme.bodySmall),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      itemValue(counts[key]),
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
          ], minimumWidth: 142),
          const SizedBox(height: 20),
          Text('Rankings', style: Theme.of(context).textTheme.titleLarge),
          const Text(
            'Las distribuciones académicas cuentan estudiantes. «No registrado» indica que falta el dato en su cuenta.',
          ),
          const SizedBox(height: 10),
          AdminGrid([
            for (final (index, key) in const [
              'matchRanking',
              'likeRanking',
              'messageRanking',
              'sentLikeRanking',
              'universities',
              'careers',
              'departments',
              'interests',
            ].indexed)
              AdminSurface(
                accent: index,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(switch (key) {
                      'universities' => 'Estudiantes por universidad',
                      'careers' => 'Estudiantes por carrera',
                      'departments' => 'Estudiantes por departamento',
                      _ => metricLabels[key]!,
                    }, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 6),
                    AdminBars(
                      (adminRows(charts[key])..sort(
                            (a, b) => (b['count'] as num).compareTo(
                              a['count'] as num,
                            ),
                          ))
                          .take(5)
                          .toList(),
                    ),
                    TextButton(
                      onPressed: () => showMetric(key),
                      child: const Text('Ver estadísticas'),
                    ),
                  ],
                ),
              ),
          ], minimumWidth: 225),
          const SizedBox(height: 20),
          Text(
            'Análisis general',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          AdminSurface(
            accent: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    final evolution = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Evolución en el tiempo',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Registros y actividad',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        AdminEvolutionChart(
                          charts,
                          daily: data['evolutionDaily'] as Map? ?? const {},
                        ),
                      ],
                    );
                    final distribution = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Distribución de usuarios',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Por estado de la cuenta',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        AdminChart(
                          'accountStates',
                          adminRows(charts['accountStates']),
                          showTotal: true,
                        ),
                      ],
                    );
                    return box.maxWidth >= 640
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 7, child: evolution),
                              const SizedBox(width: 25),
                              Expanded(flex: 3, child: distribution),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              evolution,
                              const SizedBox(height: 20),
                              distribution,
                            ],
                          );
                  },
                ),
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 10),
                for (final (index, group) in const [
                  (
                    'Estudiantes y oferta académica',
                    ['universities', 'careers'],
                  ),
                  (
                    'Interacciones y conversaciones',
                    ['interactionComparison', 'messages', 'matches'],
                  ),
                ].indexed) ...[
                  if (index > 0) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    group.$1,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  AdminGrid([
                    for (final key in group.$2)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(switch (key) {
                              'universities' => 'Estudiantes por universidad',
                              'careers' => 'Estudiantes por carrera',
                              'messages' => 'Mensajes por mes',
                              'matches' => 'Matches con y sin conversación',
                              _ => metricLabels[key]!,
                            }, style: Theme.of(context).textTheme.titleSmall),
                            const SizedBox(height: 8),
                            AdminChart(
                              key,
                              adminRows(charts[key]).take(8).toList(),
                            ),
                          ],
                        ),
                      ),
                  ], minimumWidth: 230),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Actividad del equipo',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if (adminRows(data['activity']).isEmpty)
            const Text('Sin actividades registradas.'),
          for (final row in adminRows(data['activity']))
            Card(
              margin: const EdgeInsets.only(bottom: 7),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.history),
                title: Text(itemValue(row['actor'])),
                subtitle: Text(
                  [
                    "${row['action'] ?? 'Actividad registrada'}.",
                    if ((row['reason'] ?? '').toString().isNotEmpty)
                      itemValue(row['reason']),
                    adminActivityDate(row['date']),
                  ].join('\n'),
                ),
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
                AdminDateFilter(
                  'Desde',
                  from,
                  (v) => setState(() => from = v),
                  maximum: DateTime.tryParse(to),
                ),
                AdminDateFilter(
                  'Hasta',
                  to,
                  (v) => setState(() => to = v),
                  minimum: DateTime.tryParse(from),
                ),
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
                    if (data['counts'][widget.metric] != null)
                      Text("Total: ${data['counts'][widget.metric]}"),
                    AdminChart(widget.metric, rows),
                    if (rows.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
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
    this.reportSelection = false,
  });
  final String kind, initialQuery;
  final AdminRequest request;
  final Map<String, dynamic> catalog;
  final bool matchOverview, reportSelection;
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
  Future<void> load({bool more = false, bool openExact = false}) async {
    if (busy) return;
    if (!users && !more) {
      final invalid = adminPeriodError(
        filters['from'] ?? '',
        filters['to'] ?? '',
      );
      if (invalid != null) {
        setState(() => error = invalid);
        return;
      }
    }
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
      if (mounted && users && openExact && response['exactId'] is String) {
        setState(() => busy = false);
        await detail({'id': response['exactId']});
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> detail(Map<String, dynamic> row) async {
    if (users) {
      final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => InheritedTheme.captureAll(
            context,
            AdminStudentDialog(
              id: row['id'],
              request: widget.request,
              reportOnly: widget.reportSelection,
            ),
          ),
        ),
      );
      if (changed == true && mounted) await load();
      return;
    }
    await adminDialog<void>(
      context,
      metricLabels[widget.kind]!,
      ['zodiac', 'hobbies'].contains(widget.kind)
          ? [
              AdminBars([row]),
            ]
          : chats
          ? conversationDetails(row)
          : [
              Text(switch (widget.kind) {
                'like' || 'pendingInterests' => interestStatus(row),
                'moderation' => moderationLabel(row['kind']),
                _ => 'PASS realizado por → perfil descartado',
              }),
              for (final student in adminRows(row['members']))
                ListTile(
                  dense: true,
                  title: Text(student['name']),
                  subtitle: Text(itemValue(student['email'])),
                ),
              Text(adminDate(row['date'])),
              if (row['sent'] != null)
                Text(
                  "Intereses enviados por ${adminRows(row['members']).first['name']}: ${row['sent']}",
                ),
              if (row['received'] != null)
                Text(
                  "Intereses recibidos por ${adminRows(row['members']).last['name']}: ${row['received']}",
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
        AdminSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AdminStatsButton(
                  type: widget.kind,
                  request: widget.request,
                  filters: ['hobbies', 'zodiac'].contains(widget.kind)
                      ? const {}
                      : applied,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: TextField(
                  controller: search,
                  enabled: !busy,
                  onSubmitted: (_) => load(openExact: true),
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
                academic: !['zodiac', 'hobbies'].contains(widget.kind),
                studentStatus: users,
                period: !users && !['zodiac', 'hobbies'].contains(widget.kind),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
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
                    onPressed: busy ? null : () => load(openExact: true),
                    child: const Text('Buscar'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (busy) const LinearProgressIndicator(),
        if (error != null) Text(error!),
        if (chats && widget.matchOverview && overview.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const {
                'matches': 'Matches confirmados',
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
        if (rows.isNotEmpty)
          AdminRecordList([
            for (final row in rows)
              (
                title: adminRowTitle(row),
                detail: adminRowSummary(row, includeStatus: false),
                status: row['status'],
                actions: [
                  IconButton(
                    tooltip: widget.reportSelection
                        ? 'Vista previa'
                        : 'Ver detalle',
                    icon: const Icon(Icons.visibility_outlined, size: 19),
                    onPressed: () => detail(row),
                  ),
                ],
              ),
          ]),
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
    this.reportOnly = false,
  });
  final String id;
  final AdminRequest request;
  final bool reportOnly;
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

  bool exporting = false;
  String? exportError;
  Uint8List? previewBytes;

  Future<void> export({bool preview = false}) async {
    setState(() {
      exporting = true;
      exportError = null;
    });
    try {
      final bytes =
          previewBytes ??
          await privateDownload('$adminPath/detailPdf', {
            'uid': widget.id,
            'theme': Theme.of(context).brightness == Brightness.dark
                ? 'dark'
                : 'light',
            if (preview) 'preview': true,
          });
      if (preview) {
        if (!mounted) return;
        previewBytes = bytes;
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => InheritedTheme.captureAll(
              context,
              Scaffold(
                appBar: AppBar(
                  title: const Text('Vista previa del PDF'),
                  actions: [
                    IconButton(
                      tooltip: 'Exportar PDF',
                      icon: const Icon(Icons.download),
                      onPressed: () => downloadReport(bytes),
                    ),
                  ],
                ),
                body: adminPdfPreview(bytes),
              ),
            ),
          ),
        );
      } else {
        await downloadReport(bytes);
      }
    } catch (e) {
      if (mounted) setState(() => exportError = '$e');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> downloadReport(Uint8List bytes) async {
    try {
      await widget.request('$adminPath/detailExport', {'uid': widget.id});
      await downloadAttachment(
        bytes,
        'application/pdf',
        'MatchU_detalle_estudiante.pdf',
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Widget section(Map<String, dynamic> section, {bool photos = true}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 16),
      Text(section['title'], style: Theme.of(context).textTheme.titleSmall),
      const Divider(),
      for (final row in adminRows(section['rows']))
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(itemValue(row['label'])),
          subtitle: Text(itemValue(row['value'])),
          leading: photos && row['photo'] is Map
              ? _AdminPhotoThumb(photo: Map<String, dynamic>.from(row['photo']))
              : null,
          trailing: photos && row['photo'] is Map
              ? IconButton(
                  tooltip: 'Ver fotografía',
                  icon: const Icon(Icons.photo_outlined),
                  onPressed: () {
                    final photo = row['photo'] as Map;
                    adminDialog<void>(context, 'Fotografía', [
                      AdministrationProfilePhotos(
                        user: {
                          'uid': photo['id'],
                          'photoIds': [photo['photoId']],
                          'mainPhotoId': photo['photoId'],
                        },
                      ),
                    ]);
                  },
                )
              : null,
        ),
    ],
  );

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, snapshot) {
      final data = snapshot.data?.first ?? {};
      final account = snapshot.data?.last['user'] as Map? ?? {};
      final sections = adminRows(data['sections']);
      final canAct =
          account['protected'] != true &&
          ['active', 'suspended'].contains(account['status']);
      Widget actions() => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: exporting ? null : () => export(preview: true),
            icon: const Icon(Icons.preview_outlined),
            label: const Text('Vista previa'),
          ),
          FilledButton.icon(
            onPressed: exporting || previewBytes == null
                ? null
                : () => export(),
            icon: const Icon(Icons.download),
            label: const Text('Exportar PDF'),
          ),
          if (canAct && !widget.reportOnly)
            FilledButton.tonal(
              onPressed: () => act(account['status']),
              child: Text(
                account['status'] == 'suspended'
                    ? 'Reactivar cuenta'
                    : 'Suspender cuenta',
              ),
            ),
        ],
      );
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.reportOnly
                ? 'Vista previa · Informe individual'
                : data['student']?['name'] ?? 'Detalle de estudiante',
          ),
        ),
        bottomNavigationBar: sections.isEmpty
            ? null
            : SafeArea(
                child: Material(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: actions(),
                  ),
                ),
              ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (snapshot.hasError)
                    Text('${snapshot.error}')
                  else if (!snapshot.hasData)
                    const LinearProgressIndicator(),
                  if (data['student'] case Map student)
                    AdminSurface(
                      child: Row(
                        children: [
                          _AdminPhotoThumb(
                            photo: Map<String, dynamic>.from(student),
                            size: 76,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  itemValue(student['name']),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                                Text(
                                  "${itemValue(student['university'])} · ${itemValue(student['career'])}",
                                ),
                                const SizedBox(height: 6),
                                Chip(
                                  label: Text(
                                    adminState(
                                      student['accountStatus'] ??
                                          student['status'],
                                    ),
                                  ),
                                ),
                                Text('Reporte del ${adminDate(data['date'])}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  AdminGrid([
                    for (final (index, block) in sections.indexed)
                      AdminSurface(
                        accent: index,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            section(block),
                            if (block['title'] == 'ESTADÍSTICAS INDIVIDUALES' &&
                                adminRows(data['timeline']).isNotEmpty)
                              AdminChart(
                                'individualTimeline',
                                adminRows(data['timeline']),
                              ),
                          ],
                        ),
                      ),
                  ], minimumWidth: 390),
                  if (exportError != null) Text(exportError!),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _AdminPhotoThumb extends StatefulWidget {
  const _AdminPhotoThumb({required this.photo, this.size = 40});
  final Map<String, dynamic> photo;
  final double size;
  @override
  State<_AdminPhotoThumb> createState() => _AdminPhotoThumbState();
}

class _AdminPhotoThumbState extends State<_AdminPhotoThumb> {
  late final picture = widget.photo['photoId'] == null
      ? null
      : Backend.image('/admin/users/photo', {
          'uid': widget.photo['id'],
          'id': widget.photo['photoId'],
        });
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: picture,
    builder: (context, result) => CircleAvatar(
      radius: widget.size / 2,
      backgroundColor: adminTint(context, 1),
      foregroundImage: result.hasData ? MemoryImage(result.data!) : null,
      child: Icon(
        result.hasError ? Icons.hide_image_outlined : Icons.person_outline,
        semanticLabel: result.hasError
            ? 'Fotografía temporalmente no disponible'
            : 'Fotografía de perfil',
      ),
    ),
  );
}

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({
    super.key,
    required this.request,
    required this.catalog,
    this.canViewIndividual = false,
  });
  final AdminRequest request;
  final Map<String, dynamic> catalog;
  final bool canViewIndividual;
  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  final values = <String, String>{};
  String type = 'general';
  Map<String, dynamic>? preview;
  Map<String, String>? applied;
  Uint8List? document;
  bool showingDocument = false;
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
    document = null;
    showingDocument = false;
    error = null;
  });
  Future<void> search() async {
    final invalid = adminPeriodError(values['from'] ?? '', values['to'] ?? '');
    if (invalid != null) {
      setState(() => error = invalid);
      return;
    }
    final input = {...values, 'type': type};
    setState(() {
      busy = true;
      error = null;
      preview = null;
      applied = null;
      document = null;
      showingDocument = false;
    });
    try {
      final response = await widget.request('$adminPath/preview', input);
      if (mounted) {
        setState(() {
          preview = response;
          applied = {
            ...input,
            if (response['snapshotId'] != null)
              'snapshotId': response['snapshotId'],
          };
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openPreview() async {
    final input = applied!;
    final theme = Theme.of(context);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final bytes =
          document ??
          await privateDownload('$adminPath/pdf', {
            ...input,
            'theme': theme.brightness == Brightness.dark ? 'dark' : 'light',
            'preview': true,
          });
      if (!mounted) return;
      setState(() {
        document = bytes;
        showingDocument = true;
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> exportReport() async {
    final input = applied!;
    final bytes = document!;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.request('$adminPath/pdf', {...input, 'exportOnly': true});
      await downloadAttachment(
        bytes,
        'application/pdf',
        'MatchU_${input['type']}.pdf',
      );
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget records(List<Map<String, dynamic>> rows) => rows.isEmpty
      ? const AdminSurface(child: Text('No hay registros con estos filtros.'))
      : ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Table(
            columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(3)},
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            border: TableBorder(
              horizontalInside: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
                children: const [
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Registro',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Detalle',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              for (final (index, row) in rows.indexed)
                TableRow(
                  decoration: BoxDecoration(
                    color: index.isEven
                        ? Theme.of(context).colorScheme.surface
                        : adminTint(context, 0),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(adminRowTitle(row)),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        [
                          adminRowSummary(row),
                          if (row['age'] != null) "${row['age']} años",
                          if (row['gender'] != null) itemValue(row['gender']),
                          if (row['interests'] != null)
                            itemValue(row['interests']),
                        ].where((text) => text.isNotEmpty).join(' · '),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );

  @override
  Widget build(BuildContext context) {
    final data = preview,
        charts = data?['charts'] as Map? ?? {},
        counts = data?['counts'] as Map? ?? {};
    final individual = type == 'individual';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AbsorbPointer(
          absorbing: busy,
          child: AdminSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminSelect(
                  'Tipo de reporte',
                  type,
                  {
                    if (widget.canViewIndividual)
                      'individual': 'Informe individual',
                    ...adminReportTypes,
                  },
                  (v) {
                    if (v.isNotEmpty) {
                      setState(() {
                        type = v;
                        values.clear();
                        preview = null;
                        applied = null;
                        document = null;
                        showingDocument = false;
                      });
                    }
                  },
                  width: 315,
                ),
                if (!individual) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Filtros opcionales',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  AdminFilters(
                    catalog: widget.catalog,
                    values: values,
                    change: change,
                    department: true,
                    academic: true,
                    careerLabel: type == 'careers'
                        ? 'Limitar a una carrera'
                        : 'Carrera',
                    studentStatus: [
                      'general',
                      'students',
                      'verifications',
                      'complaints',
                      'sanctions',
                    ].contains(type),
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
                    demographics: [
                      'general',
                      'students',
                      'gender',
                    ].contains(type),
                    interests: false,
                    period: true,
                  ),
                  if (type == 'interests')
                    AdminSelect(
                      'Interés',
                      values['interestId'] ?? '',
                      adminOptions(widget.catalog['interests']),
                      (v) => change('interestId', v),
                    ),
                  if (type == 'hobbies')
                    AdminSelect('Hobby', values['hobby'] ?? '', {
                      for (final r in adminRows(widget.catalog['hobbies']))
                        r['label'] as String: r['label'] as String,
                    }, (v) => change('hobby', v)),
                  if (type == 'zodiac')
                    AdminSelect('Signo zodiacal', values['zodiac'] ?? '', {
                      for (final sign
                          in (widget.catalog['signs'] as List? ?? [])
                              .whereType<String>())
                        sign: sign,
                    }, (v) => change('zodiac', v)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (individual)
          AdminSearchPage(
            kind: 'students',
            request: widget.request,
            catalog: widget.catalog,
            reportSelection: true,
          ),
        if (!individual)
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
                        document = null;
                        showingDocument = false;
                        error = null;
                      }),
                child: const Text('Limpiar'),
              ),
              FilledButton.icon(
                onPressed: busy ? null : search,
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Buscar'),
              ),
              OutlinedButton.icon(
                onPressed: busy || applied == null ? null : openPreview,
                icon: const Icon(Icons.preview_outlined, size: 18),
                label: const Text('Vista previa'),
              ),
              FilledButton.tonalIcon(
                onPressed: busy || document == null ? null : exportReport,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Exportar PDF'),
              ),
            ],
          ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) Text(error!),
        if (showingDocument && document != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Vista previa del PDF',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Cerrar vista previa',
                onPressed: () => setState(() => showingDocument = false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          SizedBox(
            height: (MediaQuery.sizeOf(context).height * .68).clamp(
              270.0,
              620.0,
            ),
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: adminPdfPreview(document!),
            ),
          ),
        ],
        if (data != null) ...[
          const SizedBox(height: 14),
          AdminSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  itemValue(data['title']),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    adminDate(data['date']),
                    itemValue(data['actor']),
                  ].join(' · '),
                ),
                Text(
                  (data['filters'] is List &&
                          (data['filters'] as List).isNotEmpty)
                      ? itemValue(data['filters'])
                      : 'Todos los registros disponibles',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AdminGrid([
            for (final (index, entry) in counts.entries.indexed)
              AdminSurface(
                accent: index,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(metricLabels[entry.key] ?? 'Registros'),
                    Text(
                      itemValue(entry.value),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
          ], minimumWidth: 180),
          const SizedBox(height: 12),
          if (data['overview'] case Map overview)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text(
                    "Matches con conversación: ${overview['withConversation']}",
                  ),
                ),
                Chip(
                  label: Text(
                    "Sin conversación: ${overview['withoutConversation']}",
                  ),
                ),
                Chip(
                  label: Text(
                    "Promedio de mensajes: ${(overview['average'] as num).toStringAsFixed(1)}",
                  ),
                ),
                Chip(
                  label: Text(
                    "Matches con conversación: ${(overview['percentage'] as num).toStringAsFixed(1)} %",
                  ),
                ),
              ],
            ),
          AdminGrid([
            for (final (index, entry) in charts.entries.indexed)
              AdminSurface(
                accent: index,
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  initiallyExpanded:
                      charts.length <= 4 ||
                      const {
                        'students',
                        'interactionComparison',
                        'matchTimeline',
                      }.contains(entry.key),
                  title: Text(metricLabels[entry.key] ?? 'Distribución'),
                  children: [
                    AdminChart(entry.key.toString(), adminRows(entry.value)),
                  ],
                ),
              ),
          ]),
          for (final section in (data['sections'] as Map? ?? {}).entries)
            if (adminRows(section.value).isNotEmpty)
              ExpansionTile(
                title: Text(
                  'Registros de ${(metricLabels[section.key] ?? section.key).toString().toLowerCase()}',
                ),
                children: [records(adminRows(section.value))],
              ),
          if (type != 'general') records(adminRows(data['items'])),
        ],
      ],
    );
  }
}
