import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'backend.dart';
import 'chat_attachments.dart' show privateDownload, attachmentNonce;
import 'browser_media_stub.dart'
    if (dart.library.js_interop) 'browser_media_web.dart';
import 'event_time.dart';

typedef InsightsRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);
String insightLabel(String key) =>
    const {
      'registered': 'Usuarios registrados',
      'accesses': 'Accesos',
      'withdrawn': 'Retirado por privacidad',
      'compatibility': 'Compatibilidad actual entre conexiones',
      'all': 'Todas',
      'users': 'Usuarios',
      'messaging': 'Mensajería',
      'searchCities': 'Ciudades buscadas',
      'searchCareers': 'Carreras buscadas',
      'searchGenders': 'Géneros buscados',
      'searchAges': 'Rangos de edad buscados',
      'searchZodiac': 'Signos buscados',
      'active': 'Cuentas activas',
      'suspended': 'Suspendidos',
      'blocked': 'Bloqueados administrativos',
      'visible': 'Perfiles visibles',
      'matches': 'Matches históricos',
      'activeMatches': 'Matches activos',
      'messages': 'Mensajes',
      'messagesSent': 'Enviados',
      'messagesReceived': 'Recibidos',
      'searches': 'Búsquedas',
      'interactions': 'Interacciones',
      'verifications': 'Verificaciones',
      'reports': 'Denuncias',
      'blocks': 'Bloqueos entre estudiantes',
      'registrationsByCity': 'Registros por ciudad',
      'matchesByCity': 'Matches por ciudad',
      'registrationsByMonth': 'Registros por período',
      'matchesByMonth': 'Matches por período',
      'gender': 'Género',
      'age': 'Edades',
      'careers': 'Carreras registradas',
      'careerInterests': 'Carreras de interés',
      'interests': 'Intereses',
      'hobbies': 'Pasatiempos',
      'intentions': 'Intenciones',
      'searchResults': 'Resultados de búsquedas',
      'interactionTypes': 'Like, Pass y Superlike',
      'messageTypes': 'Tipos de mensaje',
      'verificationStatus': 'Estados de verificación',
      'reportStatus': 'Estados de denuncia',
      'security': 'Eventos de seguridad',
      'team': 'Actividad del equipo',
      'operational': 'Operativo',
      'advanced': 'General avanzado',
      'individual': 'Individual',
      'pending': 'Pendiente',
      'approved': 'Aprobado',
      'rejected': 'Rechazado',
      'in_review': 'En revisión',
      'resolved': 'Resuelto',
      'text': 'Texto',
      'image': 'Imagen',
      'file': 'Archivo',
      'audio': 'Audio',
      'generated': 'Generado',
      'exported': 'Exportado',
    }[key] ??
    key.replaceAll('_', ' ');

class InsightsFilters extends StatelessWidget {
  const InsightsFilters({
    super.key,
    required this.from,
    required this.to,
    required this.city,
    required this.career,
    required this.enabled,
  });
  final TextEditingController from, to, city, career;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (final item in [
        (from, 'Desde (AAAA-MM-DD)'),
        (to, 'Hasta (AAAA-MM-DD)'),
        (city, 'Ciudad (opcional)'),
        (career, 'Carrera (opcional)'),
      ])
        SizedBox(
          width: 210,
          child: TextField(
            controller: item.$1,
            enabled: enabled,
            decoration: InputDecoration(labelText: item.$2),
          ),
        ),
    ],
  );
}

class InsightDataView extends StatelessWidget {
  const InsightDataView({super.key, required this.data});
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) {
    final counts = Map<String, dynamic>.from(data['counts'] ?? {}),
        charts = Map<String, dynamic>.from(data['charts'] ?? {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data['eventCoverage']?['complete'] == false)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              data['eventCoverage']['note'],
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (data['generatedAt'] != null)
          Text('Actualizado: ${laPazTime(data['generatedAt'])}'),
        if (data['source'] != null) Text('Fuente: ${data['source']}'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in counts.entries)
              SizedBox(
                width: 180,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(insightLabel(e.key)),
                        Text(
                          '${e.value}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (final e in charts.entries)
          Card(
            child: ExpansionTile(
              initiallyExpanded: [
                'registrationsByCity',
                'matchesByMonth',
                'gender',
                'age',
                'messageTypes',
              ].contains(e.key),
              title: Text(insightLabel(e.key)),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: InsightBars(
                    rows: List<Map<String, dynamic>>.from(e.value),
                  ),
                ),
              ],
            ),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Los estados actuales se distinguen de eventos del período. Un match puede figurar en las ciudades de ambos participantes. La mensajería se cuenta sin leer contenido. Los intentos fallidos solo incluyen eventos registrados por el backend.',
          ),
        ),
      ],
    );
  }
}

class InsightBars extends StatelessWidget {
  const InsightBars({super.key, required this.rows});
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Text('Sin datos para estos filtros.');
    final max = rows.fold<num>(1, (v, r) => math.max(v, r['count'] as num));
    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text(insightLabel('${row['label']}'))),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: LinearProgressIndicator(
                    value: ((row['count'] as num) / max).toDouble(),
                    minHeight: 9,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 12),
                Text('${row['count']}'),
              ],
            ),
          ),
      ],
    );
  }
}

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key, this.request = Backend.call});
  final InsightsRequest request;
  @override
  State<StatisticsPage> createState() => _StatisticsState();
}

class _StatisticsState extends State<StatisticsPage> {
  final from = TextEditingController(),
      to = TextEditingController(),
      city = TextEditingController(),
      career = TextEditingController();
  Map<String, dynamic>? data;
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in [from, to, city, career]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> load({bool refresh = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final r = await widget.request('/insights/statistics', {
        'from': from.text,
        'to': to.text,
        'city': city.text,
        'career': career.text,
        'refresh': refresh,
      });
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
      Text(
        'Estadísticas y gráficos',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      InsightsFilters(
        from: from,
        to: to,
        city: city,
        career: career,
        enabled: !busy,
      ),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: busy ? null : () => load(refresh: true),
          icon: const Icon(Icons.refresh),
          label: const Text('Actualizar indicadores'),
        ),
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!),
      if (data != null) InsightDataView(data: data!),
      const SizedBox(height: 16),
      ExpansionTile(
        title: const Text('Buscar estudiante e historial individual'),
        children: [StudentHistorySearch(request: widget.request)],
      ),
    ],
  );
}

class StudentHistorySearch extends StatefulWidget {
  const StudentHistorySearch({super.key, this.request = Backend.call});
  final InsightsRequest request;
  @override
  State<StudentHistorySearch> createState() => _StudentHistorySearchState();
}

class _StudentHistorySearchState extends State<StudentHistorySearch> {
  final q = TextEditingController();
  List<dynamic> rows = [];
  String? error;
  bool busy = false;
  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  Future<void> search() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final r = await widget.request('/insights/search', {'query': q.text});
      if (mounted) {
        setState(() {
          rows = r['items'] ?? [if (r['user'] != null) r['user']];
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: q,
        enabled: !busy,
        onSubmitted: (_) => search(),
        decoration: InputDecoration(
          labelText: 'Nombre, apellido, correo o ID',
          suffixIcon: IconButton(
            onPressed: busy ? null : search,
            icon: const Icon(Icons.search),
          ),
        ),
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!),
      for (final u in rows)
        ListTile(
          title: Text(u['name'] ?? 'Estudiante'),
          subtitle: Text(u['email'] ?? u['uid']),
          trailing: const Icon(Icons.history),
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) =>
                StudentHistoryDialog(uid: u['uid'], request: widget.request),
          ),
        ),
    ],
  );
}

class StudentHistoryDialog extends StatefulWidget {
  const StudentHistoryDialog({
    super.key,
    required this.uid,
    this.request = Backend.call,
  });
  final String uid;
  final InsightsRequest request;
  @override
  State<StudentHistoryDialog> createState() => _HistoryDialogState();
}

class _HistoryDialogState extends State<StudentHistoryDialog> {
  Map<String, dynamic>? data;
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({int? offset}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final r = await widget.request('/insights/history', {
        'uid': widget.uid,
        'offset': ?offset,
      });
      if (mounted) {
        setState(
          () => data = offset == null
              ? r
              : {
                  ...r,
                  'activity': [...data?['activity'] ?? [], ...r['activity']],
                },
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Historial individual'),
    content: SizedBox(
      width: 700,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy) const LinearProgressIndicator(),
            if (error != null) Text(error!),
            if (data != null) ...[
              Text('${data!['user']['name']} · ${data!['user']['email']}'),
              Text('Registro: ${laPazTime(data!['user']['registeredAt'])}'),
              InsightDataView(data: data!),
              const Text('Conexiones y fechas (sin conversaciones privadas)'),
              for (final m in data!['matches'] ?? [])
                ListTile(
                  dense: true,
                  title: Text('${m['id']}'),
                  subtitle: Text(
                    '${laPazTime(m['createdAt'])} · ${m['active'] == true ? 'Activo' : 'Finalizado'}',
                  ),
                ),
              const Text('Actividad registrada'),
              for (final a in data!['activity'] ?? [])
                ListTile(
                  dense: true,
                  title: Text(insightLabel(a['kind'])),
                  subtitle: Text(laPazTime(a['at'])),
                ),
              if (data!['nextOffset'] != null)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => load(offset: data!['nextOffset']),
                  child: const Text('Más actividad'),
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
    ],
  );
}

class GeneratedReportsPage extends StatefulWidget {
  const GeneratedReportsPage({
    super.key,
    required this.advanced,
    this.pdfOnly = false,
    this.request = Backend.call,
  });
  final bool advanced, pdfOnly;
  final InsightsRequest request;
  @override
  State<GeneratedReportsPage> createState() => _GeneratedReportsState();
}

class _GeneratedReportsState extends State<GeneratedReportsPage> {
  final from = TextEditingController(),
      to = TextEditingController(),
      city = TextEditingController(),
      career = TextEditingController(),
      uid = TextEditingController(),
      search = TextEditingController();
  late String kind = widget.advanced ? 'advanced' : 'operational';
  String? error, pending, signature, cursor;
  Map<String, dynamic>? report;
  List<dynamic> history = [];
  bool busy = false;
  String category = 'all', historyKind = 'all', historyStatus = 'all';
  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  @override
  void dispose() {
    for (final c in [from, to, city, career, uid, search]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get filters => {
    'from': from.text,
    'to': to.text,
    'city': city.text,
    'career': career.text,
    'category': category,
  };
  Future<void> generate() async {
    if (busy) return;
    final fingerprint = '$kind|${uid.text}|${filters.values.join('|')}';
    if (signature != fingerprint) {
      signature = fingerprint;
      pending = null;
    }
    pending ??= attachmentNonce();
    setState(() => busy = true);
    try {
      final r = await widget.request('/insights/report/create', {
        ...filters,
        'kind': kind,
        'uid': uid.text,
        'requestId': pending,
      });
      if (mounted) {
        setState(() {
          report = r;
          error = null;
          pending = null;
        });
      }
      await loadHistory();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> loadHistory({bool more = false}) async {
    try {
      final r = await widget.request('/insights/report/list', {
        ...filters,
        'query': search.text,
        'kind': historyKind,
        'status': historyStatus,
        if (more) 'cursor': cursor,
      });
      if (mounted) {
        setState(() {
          history = more ? [...history, ...r['items']] : r['items'];
          cursor = r['cursor'];
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> read(String id) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final r = await widget.request('/insights/report/read', {'id': id});
      if (mounted) setState(() => report = r);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export() async {
    if (busy || report == null) return;
    setState(() => busy = true);
    try {
      final bytes = await privateDownload('/insights/report/pdf', {
        'id': report!['id'],
      });
      await downloadAttachment(
        bytes,
        'application/pdf',
        'MatchU_${report!['id'].toString().substring(0, 10)}.pdf',
      );
      await loadHistory();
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
      Text(
        widget.pdfOnly
            ? 'Informes PDF'
            : widget.advanced
            ? 'Reportes avanzados'
            : 'Reportes operativos',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      InsightsFilters(
        from: from,
        to: to,
        city: city,
        career: career,
        enabled: !busy,
      ),
      if (widget.advanced)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Wrap(
            spacing: 8,
            children: [
              for (final k in ['advanced', 'individual', 'operational'])
                ChoiceChip(
                  label: Text(insightLabel(k)),
                  selected: kind == k,
                  onSelected: busy ? null : (_) => setState(() => kind = k),
                ),
            ],
          ),
        ),
      if (kind == 'individual')
        TextField(
          controller: uid,
          enabled: !busy,
          decoration: const InputDecoration(
            labelText: 'ID del estudiante',
            helperText:
                'Puedes obtenerlo desde Usuarios o el buscador de historial.',
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: DropdownMenu<String>(
          label: const Text('Categoría del informe'),
          initialSelection: category,
          enabled: !busy,
          dropdownMenuEntries: [
            for (final v in [
              'all',
              'users',
              'verifications',
              'reports',
              'security',
              'interactions',
              'messaging',
            ])
              DropdownMenuEntry(value: v, label: insightLabel(v)),
          ],
          onSelected: (v) {
            if (v != null) setState(() => category = v);
          },
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: busy ? null : generate,
          icon: const Icon(Icons.description_outlined),
          label: const Text('Generar vista previa'),
        ),
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!),
      if (report != null)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Vista previa confidencial'),
                Text('Responsable: ${report!['metadata']['actorLabel']}'),
                Text('Fecha: ${laPazTime(report!['metadata']['createdAt'])}'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Indicador')),
                      DataColumn(label: Text('Total'), numeric: true),
                    ],
                    rows: [
                      for (final e
                          in (report!['data']['counts'] as Map).entries)
                        DataRow(
                          cells: [
                            DataCell(Text(insightLabel(e.key.toString()))),
                            DataCell(Text(e.value.toString())),
                          ],
                        ),
                    ],
                  ),
                ),
                InsightDataView(
                  data: {
                    ...Map<String, dynamic>.from(report!['data']),
                    'counts': <String, dynamic>{},
                  },
                ),
                if (report!['data']['user'] != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Estudiante: ${report!['data']['user']['name']}'),
                      Text('Correo: ${report!['data']['user']['email']}'),
                      for (final m in report!['data']['matches'] ?? [])
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.favorite_outline),
                          title: Text('Match · ${laPazTime(m['createdAt'])}'),
                          subtitle: Text(
                            m['active'] == true ? 'Activo' : 'Finalizado',
                          ),
                        ),
                      for (final a in report!['data']['activity'] ?? [])
                        ListTile(
                          dense: true,
                          title: Text(insightLabel(a['kind'])),
                          subtitle: Text(laPazTime(a['at'])),
                        ),
                    ],
                  ),
                if (widget.advanced)
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : export,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Exportar PDF'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 20),
      TextField(
        controller: search,
        onSubmitted: (_) => loadHistory(),
        decoration: InputDecoration(
          labelText: 'Buscar reportes por nombre, correo o tipo',
          suffixIcon: IconButton(
            onPressed: busy ? null : () => loadHistory(),
            icon: const Icon(Icons.search),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            DropdownMenu<String>(
              label: const Text('Tipo'),
              initialSelection: historyKind,
              enabled: !busy,
              dropdownMenuEntries: [
                for (final v in [
                  'all',
                  'operational',
                  if (widget.advanced) 'advanced',
                  if (widget.advanced) 'individual',
                ])
                  DropdownMenuEntry(value: v, label: insightLabel(v)),
              ],
              onSelected: (v) {
                if (v != null) {
                  setState(() => historyKind = v);
                  loadHistory();
                }
              },
            ),
            DropdownMenu<String>(
              label: const Text('Estado'),
              initialSelection: historyStatus,
              enabled: !busy,
              dropdownMenuEntries: [
                for (final v in ['all', 'generated', 'exported', 'withdrawn'])
                  DropdownMenuEntry(value: v, label: insightLabel(v)),
              ],
              onSelected: (v) {
                if (v != null) {
                  setState(() => historyStatus = v);
                  loadHistory();
                }
              },
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : () => loadHistory(),
              icon: const Icon(Icons.filter_alt_outlined),
              label: const Text('Aplicar filtros'),
            ),
          ],
        ),
      ),
      if (history.isEmpty && !busy)
        const Text('No hay reportes generados con estos filtros.'),
      for (final row in history)
        ListTile(
          title: Text(
            '${insightLabel(row['kind'])} · ${row['targetName'] ?? row['actorLabel']}',
          ),
          subtitle: Text(
            '${laPazTime(row['createdAt'])} · ${insightLabel(row['status'])}',
          ),
          trailing: const Icon(Icons.visibility_outlined),
          onTap: busy ? null : () => read(row['id']),
        ),
      if (cursor != null)
        TextButton(
          onPressed: busy ? null : () => loadHistory(more: true),
          child: const Text('Cargar más reportes'),
        ),
    ],
  );
}
