import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import 'backend.dart';
import 'event_time.dart';
import 'match_visuals.dart';

String _requestId() => List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
String reportStatus(String value) =>
    const {
      'pending': 'Pendiente',
      'in_review': 'En revisión',
      'resolved': 'Resuelta',
      'rejected': 'Rechazada',
    }[value] ??
    'Estado no disponible';
typedef ReportRequest = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>,
);
const _officialChatReasons = [
  'Acoso',
  'Mensajes inapropiados',
  'Amenazas',
  'Perfil falso',
  'Comportamiento ofensivo',
  'Otros',
];

Future<void> showReportDialog(
  BuildContext context, {
  required String targetUid,
  required String targetName,
  ReportRequest? request,
  Stream<List<Map<String, dynamic>>>? reasons,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _ReportDialog(
    targetUid: targetUid,
    targetName: targetName,
    request: request,
    reasons: reasons,
  ),
);

class _ReportDialog extends StatefulWidget {
  const _ReportDialog({
    required this.targetUid,
    required this.targetName,
    this.request,
    this.reasons,
  });
  final String targetUid, targetName;
  final ReportRequest? request;
  final Stream<List<Map<String, dynamic>>>? reasons;
  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  late final reasonSource =
      widget.reasons ??
      FirebaseFirestore.instance
          .collection('categories')
          .where('type', isEqualTo: 'reportReason')
          .snapshots()
          .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  final custom = TextEditingController(), details = TextEditingController();
  String? reasonId, reasonLabel, error;
  bool busy = false;
  Uint8List? image;
  String submissionId = _requestId(), uploadId = _requestId();
  @override
  void dispose() {
    custom.dispose();
    details.dispose();
    super.dispose();
  }

  Future<void> choose() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw const ApiException('La evidencia debe pesar como máximo 5 MB.');
      }
      if (mounted) {
        setState(() {
          image = bytes;
          uploadId = _requestId();
          submissionId = _requestId();
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> submit() async {
    if (reasonId == null ||
        (reasonLabel == 'Otros' &&
            (custom.text.trim().length < 3 ||
                custom.text.trim().toLowerCase() == 'otros'))) {
      setState(
        () => error =
            'Selecciona un motivo y completa el texto cuando elijas Otros.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      String? evidence;
      if (image != null) {
        final result = await Backend.upload(
          '/reports/evidence',
          image!,
          uploadId,
        );
        evidence = result['evidenceId'];
      }
      await (widget.request ?? ((path, body) => Backend.call(path, body)))(
        '/reports/submit',
        {
          'requestId': submissionId,
          'targetUid': widget.targetUid,
          'reasonId': reasonId,
          'customReason': reasonLabel == 'Otros' ? custom.text : '',
          'details': details.text,
          'evidenceId': evidence,
        },
      );
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Denuncia enviada. El equipo la revisará.'),
          ),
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
    title: Text('Denunciar a ${widget.targetName}'),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Describe lo ocurrido. La información y la evidencia se compartirán únicamente con el personal autorizado.',
            ),
            const SizedBox(height: 16),
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: reasonSource,
              builder: (context, s) {
                if (s.hasError) {
                  return const Text(
                    'No se pudieron cargar los motivos. Cierra e inténtalo nuevamente.',
                  );
                }
                if (!s.hasData) return const LinearProgressIndicator();
                final rows =
                    s.data!
                        .where(
                          (d) =>
                              d['enabled'] == true &&
                              (widget.reasons != null ||
                                  _officialChatReasons.contains(d['label'])),
                        )
                        .toList()
                      ..sort(
                        (a, b) => a['label'] == 'Otros'
                            ? 1
                            : b['label'] == 'Otros'
                            ? -1
                            : (a['label'] as String).compareTo(b['label']),
                      );
                return CompactDropdown<String>(
                  initialValue: reasonId,
                  decoration: const InputDecoration(labelText: 'Motivo'),
                  items: rows
                      .map(
                        (d) => DropdownMenuItem(
                          value: d['id'] as String,
                          child: Text(d['label']),
                        ),
                      )
                      .toList(),
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          reasonId = v;
                          reasonLabel = rows.firstWhere(
                            (d) => d['id'] == v,
                          )['label'];
                          error = null;
                          submissionId = _requestId();
                        }),
                );
              },
            ),
            if (reasonLabel == 'Otros') ...[
              const SizedBox(height: 12),
              TextField(
                controller: custom,
                enabled: !busy,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                onChanged: (_) => submissionId = _requestId(),
                decoration: const InputDecoration(
                  labelText: 'Escribe el motivo',
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: details,
              enabled: !busy,
              maxLength: 1500,
              minLines: 2,
              maxLines: 5,
              onChanged: (_) => submissionId = _requestId(),
              decoration: const InputDecoration(
                labelText: 'Detalles adicionales (opcional)',
              ),
            ),
            const SizedBox(height: 12),
            if (image != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  image!,
                  height: 180,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Text(
                    'Selecciona una imagen JPG, PNG o WebP válida.',
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        image = null;
                        submissionId = _requestId();
                      }),
                icon: const Icon(Icons.close),
                label: const Text('Quitar evidencia'),
              ),
            ],
            OutlinedButton.icon(
              onPressed: busy ? null : choose,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                image == null
                    ? 'Adjuntar evidencia (opcional)'
                    : 'Sustituir evidencia',
              ),
            ),
            const Text('JPG, PNG o WebP · máximo 5 MB.'),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error!),
              ),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: busy ? null : submit,
        child: const Text('Enviar denuncia'),
      ),
    ],
  );
}

class ReportsPanel extends StatefulWidget {
  const ReportsPanel({super.key, this.request});
  final ReportRequest? request;
  @override
  State<ReportsPanel> createState() => _ReportsPanelState();
}

class _ReportsPanelState extends State<ReportsPanel> {
  Future<Map<String, dynamic>> request(
    String path,
    Map<String, dynamic> body,
  ) => widget.request?.call(path, body) ?? Backend.call(path, body);
  String status = 'pending';
  bool busy = true;
  String? error, cursor;
  List<Map<String, dynamic>> rows = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool more = false}) async {
    setState(() {
      busy = true;
      error = null;
      if (!more) {
        rows = [];
        cursor = null;
      }
    });
    try {
      final result = await request('/reports/list', {
        'status': status,
        if (more) 'cursor': cursor,
      });
      if (mounted) {
        setState(() {
          rows = [
            if (more) ...rows,
            ...List<Map<String, dynamic>>.from(result['items']),
          ];
          cursor = result['cursor'];
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review(Map<String, dynamic> report, String next) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ReportReviewDialog(report: report, next: next, request: request),
    );
    if (mounted) await load();
  }

  Future<void> evidence(String id) async {
    final future = Backend.image('/reports/evidence-bytes', {'id': id});
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Evidencia privada'),
        content: SizedBox(
          width: 480,
          height: 340,
          child: FutureBuilder<Uint8List>(
            future: future,
            builder: (context, s) {
              if (s.hasError) return Text('${s.error}');
              if (!s.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return Image.memory(s.data!, fit: BoxFit.contain);
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'Denuncias',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          IconButton(
            tooltip: 'Actualizar denuncias',
            onPressed: busy ? null : () => load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'pending', label: Text('Pendientes')),
            ButtonSegment(value: 'in_review', label: Text('En revisión')),
            ButtonSegment(value: 'resolved', label: Text('Resueltas')),
          ],
          selected: {status},
          onSelectionChanged: busy
              ? null
              : (s) {
                  setState(() => status = s.first);
                  load();
                },
        ),
      ),
      const SizedBox(height: 16),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!),
      if (!busy && error == null && rows.isEmpty)
        Text(
          'No hay denuncias ${status == 'pending'
              ? 'pendientes.'
              : status == 'in_review'
              ? 'en revisión.'
              : 'resueltas.'}',
        ),
      ...rows.map(
        (r) => Card(
          child: ExpansionTile(
            title: Text(
              r['reason'] ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(reportStatus(r['status'])),
            textColor: Theme.of(context).colorScheme.onSurface,
            collapsedTextColor: Theme.of(context).colorScheme.onSurface,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r['reason'] ?? '',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cuenta denunciada: ${r['targetName'] ?? 'Estudiante'}',
                    ),
                    Text('Enviada por: ${r['reporterName'] ?? 'Estudiante'}'),
                    Text('Estado: ${reportStatus(r['status'])}'),
                    Text('Fecha: ${laPazTime(r['createdAt'])}'),
                    if ((r['details'] ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(r['details']),
                      ),
                    if (r['reviewerName'] != null)
                      Text('Responsable: ${r['reviewerName']}'),
                    if ((r['decision'] ?? '').isNotEmpty)
                      Text('Decisión: ${r['decision']}'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (r['hasEvidence'] == true)
                          OutlinedButton.icon(
                            onPressed: () => evidence(r['id']),
                            icon: const Icon(Icons.lock_outline),
                            label: const Text('Ver evidencia'),
                          ),
                        if (r['status'] == 'pending')
                          OutlinedButton(
                            onPressed: () => review(r, 'in_review'),
                            child: const Text('Iniciar revisión'),
                          ),
                        if (r['status'] != 'resolved')
                          FilledButton(
                            onPressed: () => review(r, 'resolved'),
                            child: const Text('Resolver'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      if (cursor != null)
        TextButton(
          onPressed: busy ? null : () => load(more: true),
          child: const Text('Cargar más denuncias'),
        ),
    ],
  );
}

class _ReportReviewDialog extends StatefulWidget {
  const _ReportReviewDialog({
    required this.report,
    required this.next,
    required this.request,
  });
  final Map<String, dynamic> report;
  final String next;
  final ReportRequest request;
  @override
  State<_ReportReviewDialog> createState() => _ReportReviewDialogState();
}

class _ReportReviewDialogState extends State<_ReportReviewDialog> {
  final decision = TextEditingController();
  bool submitting = false;
  String? note;
  @override
  void dispose() {
    decision.dispose();
    super.dispose();
  }

  Future<void> confirm() async {
    if (widget.next == 'resolved' && decision.text.trim().length < 3) {
      setState(() => note = 'Escribe una decisión antes de continuar.');
      return;
    }
    setState(() => submitting = true);
    try {
      await widget.request('/reports/review', {
        'id': widget.report['id'],
        'status': widget.next,
        'decision': decision.text,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          note = '$e';
          submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !submitting,
    child: AlertDialog(
      title: Text(
        widget.next == 'resolved' ? 'Resolver denuncia' : 'Iniciar revisión',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.report['reason'] ?? ''),
              if (widget.next == 'resolved') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: decision,
                  enabled: !submitting,
                  maxLength: 1500,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Decisión y motivo',
                  ),
                ),
                const Text(
                  'Cerrar la denuncia registra la decisión; las sanciones sobre la cuenta se gestionan por separado.',
                ),
              ],
              if (note != null) Text(note!),
              if (submitting) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: submitting ? null : confirm,
          child: const Text('Confirmar'),
        ),
      ],
    ),
  );
}
