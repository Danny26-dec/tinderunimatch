import 'package:flutter/material.dart';

import 'admin_stage2_widgets.dart';
import 'backend.dart';
import 'card_review_dialog.dart';
import 'chat_attachments.dart' show attachmentNonce;

const verificationTabs = {
  'pending': 'Pendientes',
  'approved': 'Aprobadas',
  'rejected': 'Rechazadas',
};
const complaintTabs = {
  'pending': 'Pendientes',
  'in_review': 'En revisión',
  'resolved': 'Resueltas',
  'rejected': 'Rechazadas',
};

class AdminModerationPage extends StatefulWidget {
  const AdminModerationPage({
    super.key,
    required this.request,
    required this.verifications,
  });
  final AdminRequest request;
  final bool verifications;
  @override
  State<AdminModerationPage> createState() => _AdminModerationPageState();
}

class _AdminModerationPageState extends State<AdminModerationPage> {
  final search = TextEditingController();
  String tab = 'pending', reason = '', from = '', to = '';
  List<Map<String, dynamic>> rows = [];
  Map<String, dynamic> applied = {}, result = {};
  Map<String, String> reasons = {};
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (!widget.verifications) resetPeriod();
    load();
  }

  void resetPeriod() {
    final today = adminToday();
    from = adminDateInput(DateTime(today.year, today.month));
    to = adminDateInput(today);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    if (busy) return;
    if (!more && !widget.verifications) {
      final invalid = adminPeriodError(from, to);
      if (invalid != null) {
        setState(() => error = invalid);
        return;
      }
    }
    final input = more
        ? {
            ...applied,
            if (widget.verifications)
              'cursor': result['cursor']
            else
              'offset': result['next'],
          }
        : {
            'status': tab,
            if (!widget.verifications) ...{
              'query': search.text,
              'reasonId': reason,
              'from': from,
              'to': to,
            },
          };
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
        widget.verifications
            ? '/verifications/list'
            : '/reports/moderation-list',
        input,
      );
      if (mounted) {
        setState(() {
          result = response;
          rows = [if (more) ...rows, ...adminRows(response['items'])];
          if (!widget.verifications) {
            reasons = adminOptions(response['reasons']);
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review(Map<String, dynamic> row) async {
    final person = Map<String, dynamic>.from(row['student'] as Map? ?? {});
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => CardReviewDialog(
        id: row['id'],
        pending: row['status'] == 'pending',
        student: person,
        confirmDecision: true,
      ),
    );
    if (changed == true && mounted) await load();
  }

  Future<void> evidence(String id) async {
    final bytes = Backend.image('/reports/evidence-bytes', {'id': id});
    await adminDialog<void>(context, 'Evidencia de la denuncia', [
      FutureBuilder(
        future: bytes,
        builder: (context, s) {
          if (s.hasError) return Text('${s.error}');
          if (!s.hasData) return const LinearProgressIndicator();
          return Image.memory(s.data!, fit: BoxFit.contain);
        },
      ),
    ]);
  }

  Future<void> complaint(Map<String, dynamic> row) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(itemValue(row['reason'])),
        content: SizedBox(
          width: 490,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Denunciante: ${itemValue(row['reporterName'])}"),
                Text("Denunciado: ${itemValue(row['targetName'])}"),
                Text("Fecha: ${adminDate(row['date'])}"),
                Text("Estado: ${adminState(row['status'])}"),
                Text("Descripción: ${itemValue(row['details'])}"),
                if (row['hasEvidence'] == true)
                  OutlinedButton.icon(
                    onPressed: () => evidence(row['id']),
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Ver evidencia adjunta'),
                  ),
                const SizedBox(height: 10),
                const Text('Historial'),
                if (adminRows(row['history']).isEmpty &&
                    row['decision'] != null &&
                    row['decision'] != '')
                  Text("${itemValue(row['reviewerName'])}: ${row['decision']}"),
                for (final item in adminRows(row['history']))
                  ListTile(
                    dense: true,
                    title: Text(
                      "${item['label'] ?? 'Actividad registrada'} · ${itemValue(item['actorName'])}",
                    ),
                    subtitle: Text(
                      "${itemValue(item['reason'])} · ${adminDate(item['at'])}${item['until'] == null ? '' : ' · hasta ${adminDate(item['until'])}'}",
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
          if (['pending', 'in_review'].contains(row['status']))
            FilledButton(
              onPressed: () async {
                final saved = await showDialog<bool>(
                  context: ctx,
                  barrierDismissible: false,
                  builder: (_) => _ComplaintDecision(
                    id: row['id'],
                    request: widget.request,
                  ),
                );
                if (saved == true && ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Resolver denuncia'),
            ),
        ],
      ),
    );
    if (changed == true && mounted) await load();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AdminSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: AdminStatsButton(
                type: widget.verifications ? 'verifications' : 'complaints',
                request: widget.request,
                filters: widget.verifications
                    ? const {}
                    : ({...applied}..remove('status')),
              ),
            ),
            AdminTabs(
              widget.verifications ? verificationTabs : complaintTabs,
              tab,
              (value) {
                if (!busy && value != tab) {
                  setState(() => tab = value);
                  load();
                }
              },
            ),
            if (!widget.verifications) ...[
              const SizedBox(height: 12),
              TextField(
                controller: search,
                enabled: !busy,
                onSubmitted: (_) => load(),
                decoration: const InputDecoration(
                  labelText: 'Denunciante o denunciado',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AdminSelect(
                    'Motivo',
                    reason,
                    reasons,
                    (v) => setState(() => reason = v),
                  ),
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
                    onPressed: busy
                        ? null
                        : () {
                            search.clear();
                            reason = '';
                            resetPeriod();
                            setState(() => tab = 'pending');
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
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (busy) const LinearProgressIndicator(),
      if (error != null)
        AdminSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(error!),
              TextButton(onPressed: load, child: const Text('Reintentar')),
            ],
          ),
        ),
      if (!busy && error == null && rows.isEmpty)
        AdminSurface(
          accent: 1,
          child: ListTile(
            leading: Icon(
              widget.verifications
                  ? Icons.verified_user_outlined
                  : Icons.flag_outlined,
            ),
            title: Text(
              widget.verifications
                  ? 'Sin solicitudes ${verificationTabs[tab]!.toLowerCase()}'
                  : 'Sin denuncias en este período',
            ),
            subtitle: const Text(
              'Consulta otra pestaña o modifica los filtros disponibles.',
            ),
          ),
        ),
      if (rows.isNotEmpty)
        AdminRecordList([
          for (final row in rows)
            (
              title: widget.verifications
                  ? itemValue(row['student']?['displayName'])
                  : "${row['reporterName']} → ${row['targetName']}",
              detail: widget.verifications
                  ? [
                      itemValue(row['student']?['university']),
                      itemValue(row['student']?['career']),
                      'Solicitud ${adminDate(row['createdAt'])}',
                      if (row['reviewedAt'] != null)
                        'Revisión ${adminDate(row['reviewedAt'])}',
                      if (row['reason'] != null && row['reason'] != '')
                        row['reason'],
                    ].join(' · ')
                  : "${row['reason']} · ${adminDate(row['date'])}",
              status: row['status'],
              actions: [
                if (widget.verifications && tab == 'pending')
                  OutlinedButton(
                    onPressed: () => review(row),
                    child: const Text('Revisar'),
                  )
                else
                  IconButton(
                    tooltip: 'Ver detalle',
                    icon: const Icon(Icons.visibility_outlined, size: 19),
                    onPressed: () =>
                        widget.verifications ? review(row) : complaint(row),
                  ),
              ],
            ),
        ]),
      if (result['cursor'] != null || result['next'] != null)
        TextButton(
          onPressed: busy ? null : () => load(more: true),
          child: const Text('Cargar más'),
        ),
    ],
  );
}

class _ComplaintDecision extends StatefulWidget {
  const _ComplaintDecision({required this.id, required this.request});
  final String id;
  final AdminRequest request;
  @override
  State<_ComplaintDecision> createState() => _ComplaintDecisionState();
}

class _ComplaintDecisionState extends State<_ComplaintDecision> {
  static const options = {
    'review': 'Continuar en revisión',
    'warn': 'Advertir',
    'temporary': 'Suspender temporalmente',
    'permanent': 'Suspender permanentemente',
    'reject': 'Rechazar denuncia',
  };
  final reason = TextEditingController();
  String action = 'review', duration = '1';
  bool busy = false;
  String? error, requestId, fingerprint;
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final key = "$action:$duration:${reason.text.trim()}";
    if (key != fingerprint) {
      requestId = attachmentNonce();
      fingerprint = key;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.request('/reports/moderate', {
        'id': widget.id,
        'action': action,
        'reason': reason.text,
        if (action == 'temporary') 'days': int.parse(duration),
        'requestId': requestId,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: const Text('Resolver denuncia'),
      content: SizedBox(
        width: 395,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: action,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Decisión'),
                items: [
                  for (final o in options.entries)
                    DropdownMenuItem(value: o.key, child: Text(o.value)),
                ],
                onChanged: busy ? null : (v) => setState(() => action = v!),
              ),
              if (action == 'temporary') ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: duration,
                  decoration: const InputDecoration(labelText: 'Duración'),
                  items: const [
                    DropdownMenuItem(value: '1', child: Text('24 horas')),
                    DropdownMenuItem(value: '3', child: Text('3 días')),
                    DropdownMenuItem(value: '7', child: Text('7 días')),
                    DropdownMenuItem(value: '30', child: Text('30 días')),
                  ],
                  onChanged: busy ? null : (v) => setState(() => duration = v!),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: reason,
                enabled: !busy,
                minLines: 2,
                maxLines: 4,
                maxLength: 1500,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Motivo obligatorio',
                ),
              ),
              if (error != null)
                AdminSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(error!)],
                  ),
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
          onPressed: busy || reason.text.trim().length < 3 ? null : submit,
          child: Text(
            action == 'reject' ? 'Confirmar rechazo' : 'Confirmar decisión',
          ),
        ),
      ],
    ),
  );
}
