import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'backend.dart';

class CardEvidence {
  const CardEvidence({required this.bytes, required this.status, this.proofId});
  final Uint8List bytes;
  final String status;
  final String? proofId;
}

abstract class CardReviewGateway {
  Future<CardEvidence> open(String id);
  Future<void> decide(String id, String status, String reason);
}

class BackendCardReviewGateway implements CardReviewGateway {
  @override
  Future<CardEvidence> open(String id) async {
    final data = await Backend.call('/media/card', {'id': id});
    final bytes = await Backend.image('/media/card-bytes', {'id': id});
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
    return CardEvidence(
      bytes: bytes,
      status: data['status'] ?? 'unknown',
      proofId: data['proofId'],
    );
  }

  @override
  Future<void> decide(String id, String status, String reason) async {
    final fresh = await Backend.call('/media/card', {'id': id});
    if (fresh['status'] != 'pending' || fresh['proofId'] == null) {
      throw const ApiException(
        'Esta solicitud ya fue revisada o sustituida. Actualiza la lista.',
      );
    }
    await Backend.call('/verifications/review', {
      'id': id,
      'proofId': fresh['proofId'],
      'status': status,
      'reason': reason,
    });
  }
}

class CardReviewDialog extends StatefulWidget {
  const CardReviewDialog({
    super.key,
    required this.id,
    required this.pending,
    this.student,
    this.gateway,
  });
  final String id;
  final bool pending;
  final Map<String, dynamic>? student;
  final CardReviewGateway? gateway;
  @override
  State<CardReviewDialog> createState() => _CardReviewDialogState();
}

class _CardReviewDialogState extends State<CardReviewDialog> {
  late final CardReviewGateway gateway =
      widget.gateway ?? BackendCardReviewGateway();
  late Future<CardEvidence> evidence = gateway.open(widget.id);
  final reason = TextEditingController();
  bool busy = false;
  String message = '';
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  void reload() {
    setState(() {
      message = '';
      evidence = gateway.open(widget.id);
    });
  }

  Future<void> decide(String status) async {
    if (status == 'rejected' && reason.text.trim().length < 3) {
      setState(() => message = 'Indica el motivo del rechazo.');
      return;
    }
    setState(() => busy = true);
    try {
      await gateway.decide(widget.id, status, reason.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => message = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    child: SizedBox(
      width: 660,
      height: MediaQuery.sizeOf(context).height * 0.9,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Revisión privada del carnet',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar revisión',
                  onPressed: busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<CardEvidence>(
              future: evidence,
              builder: (context, s) {
                if (s.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(s.error.toString()),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: busy ? null : reload,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar abrir carnet'),
                        ),
                      ],
                    ),
                  );
                }
                if (s.connectionState != ConnectionState.done || !s.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final data = s.data!,
                    canReview =
                        widget.pending &&
                        data.status == 'pending' &&
                        data.proofId != null;
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.student != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  '${widget.student!['displayName'] ?? 'Estudiante'} · ${widget.student!['age'] ?? ''} años\n${widget.student!['career'] ?? ''} · Semestre ${widget.student!['semester'] ?? ''}',
                                ),
                              ),
                            InteractiveViewer(
                              child: Image.memory(
                                data.bytes,
                                height: 300,
                                fit: BoxFit.contain,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: busy ? null : reload,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Actualizar evidencia privada'),
                            ),
                            if (canReview)
                              TextField(
                                controller: reason,
                                enabled: !busy,
                                minLines: 2,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Motivo del rechazo',
                                  helperText:
                                      'Obligatorio únicamente para rechazar',
                                ),
                              ),
                            if (!canReview)
                              const Text(
                                'Esta solicitud ya fue revisada o sustituida. Cierra y actualiza la lista.',
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (message.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(message),
                      ),
                    if (busy) const LinearProgressIndicator(),
                    if (canReview)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: busy ? null : () => decide('approved'),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Aprobar carnet'),
                            ),
                            OutlinedButton.icon(
                              onPressed: busy ? null : () => decide('rejected'),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('Rechazar carnet'),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
