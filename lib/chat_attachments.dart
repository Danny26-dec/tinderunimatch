import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'dart:convert';

import 'attachment_data.dart';
import 'backend.dart';
import 'browser_media_stub.dart'
    if (dart.library.js_interop) 'browser_media_web.dart';

String attachmentNonce() => List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
Future<Uint8List> privateDownload(
  String path,
  Map<String, dynamic> body,
) async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (token == null) throw const ApiException('Inicia sesión.');
  final r = await http
      .post(
        Uri.parse('${Backend.base}$path'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      )
      .timeout(const Duration(seconds: 90));
  if (r.statusCode != 200) {
    throw ApiException(
      (jsonDecode(r.body) as Map)['error'] ?? 'No se pudo descargar.',
    );
  }
  return r.bodyBytes;
}

class ChatAttachmentComposer extends StatefulWidget {
  const ChatAttachmentComposer({
    super.key,
    required this.matchId,
    required this.input,
  });
  final String matchId;
  final Widget input;
  @override
  State<ChatAttachmentComposer> createState() => _ComposerState();
}

class _ComposerState extends State<ChatAttachmentComposer> {
  bool busy = false, recording = false;
  String? error, requestId, kind;
  ChosenAttachment? pending;
  final capture = AudioCapture();
  Timer? timer;
  int seconds = 0;
  @override
  void dispose() {
    capture.cancel();
    timer?.cancel();
    super.dispose();
  }

  Future<void> choose(String type) async {
    if (busy || recording) return;
    try {
      final file = await pickAttachment(type);
      if (file != null && mounted) await confirm(file, type);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> confirm(ChosenAttachment file, String type) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(type == 'audio' ? 'Audio grabado' : file.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (type == 'image')
              SizedBox(
                width: 320,
                height: 220,
                child: Image.memory(
                  file.bytes,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Text('La imagen no se pudo previsualizar.'),
                ),
              ),
            Text(
              '${(file.bytes.length / 1024).toStringAsFixed(1)} KB · Privado para participantes',
            ),
            if (type == 'audio')
              TextButton.icon(
                onPressed: () async {
                  try {
                    await playAttachment(file.bytes, file.mime);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text('No se pudo reproducir el audio: $e'),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Escuchar antes de enviar'),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    stopAttachmentPlayback();
    if (yes == true && mounted) {
      setState(() {
        pending = file;
        kind = type;
        requestId = attachmentNonce();
      });
      await send();
    }
  }

  Future<void> record() async {
    if (busy) return;
    if (recording) {
      timer?.cancel();
      setState(() => busy = true);
      try {
        final file = await capture.stop();
        if (mounted) {
          setState(() {
            recording = false;
            busy = false;
          });
          if (file != null) await confirm(file, 'audio');
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            error = '$e';
            recording = false;
            busy = false;
          });
        }
      }
      return;
    }
    try {
      setState(() => busy = true);
      await capture.start();
      if (!mounted) {
        capture.cancel();
        return;
      }
      setState(() {
        recording = true;
        seconds = 0;
        busy = false;
        error = null;
      });
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => seconds++);
        if (seconds >= 120) {
          t.cancel();
          record();
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = '$e';
        });
      }
    }
  }

  Future<void> send() async {
    if (busy || pending == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final user = FirebaseAuth.instance.currentUser,
          token = await user?.getIdToken();
      if (token == null) throw const ApiException('Inicia sesión.');
      final file = pending!;
      final r = await http
          .post(
            Uri.parse('${Backend.base}/chat/upload'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/octet-stream',
              'X-Request-Id': requestId!,
              'X-Match-Id': widget.matchId,
              'X-Media-Kind': kind!,
              'X-File-Name': Uri.encodeComponent(file.name),
            },
            body: file.bytes,
          )
          .timeout(const Duration(seconds: 110));
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      if (r.statusCode != 200) {
        throw ApiException(data['error'] ?? 'No se pudo enviar el archivo.');
      }
      await Backend.call('/chat/send', {
        'matchId': widget.matchId,
        'requestId': requestId,
        'attachmentId': data['id'],
      });
      if (mounted) setState(() => pending = null);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (busy) const LinearProgressIndicator(),
      if (error != null)
        Text(
          error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          if (recording) Text('$seconds / 120 s'),
          if (pending != null && !busy)
            TextButton(
              onPressed: send,
              child: const Text('Reintentar adjunto'),
            ),
          if (pending != null && !busy)
            TextButton(
              onPressed: () => setState(() => pending = null),
              child: const Text('Descartar intento'),
            ),
        ],
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          PopupMenuButton<String>(
            enabled: !busy && !recording,
            tooltip: 'Adjuntar',
            onSelected: choose,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'image', child: Text('Imagen')),
              PopupMenuItem(
                value: 'file',
                child: Text('PDF o documento de texto'),
              ),
              PopupMenuItem(value: 'audio', child: Text('Archivo de audio')),
            ],
            icon: const Icon(Icons.attach_file),
          ),
          IconButton(
            onPressed: busy ? null : record,
            tooltip: recording ? 'Detener grabación' : 'Grabar audio',
            icon: Icon(recording ? Icons.stop_circle_outlined : Icons.mic_none),
          ),
          Expanded(child: widget.input),
        ],
      ),
    ],
  );
}

class ChatAttachmentBubble extends StatefulWidget {
  const ChatAttachmentBubble({super.key, required this.message});
  final Map<String, dynamic> message;
  @override
  State<ChatAttachmentBubble> createState() => _BubbleState();
}

class _BubbleState extends State<ChatAttachmentBubble> {
  late final Future<Uint8List>? image =
      widget.message['type'] == 'image' &&
          widget.message['attachmentRemoved'] != true
      ? privateDownload('/chat/read', {'id': widget.message['attachmentId']})
      : null;
  bool busy = false;
  String? error;
  Future<void> open() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final bytes = await privateDownload('/chat/read', {
        'id': widget.message['attachmentId'],
      });
      if (mounted) {
        await downloadAttachment(
          bytes,
          widget.message['mime'] ?? 'application/octet-stream',
          widget.message['name'] ?? 'Adjunto',
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    if (m['attachmentRemoved'] == true) {
      return const Text('Adjunto retirado por eliminación de cuenta');
    }
    if (m['type'] == 'audio') {
      return _AudioMessage(message: m);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (image != null)
          FutureBuilder<Uint8List>(
            future: image,
            builder: (_, s) => s.hasData
                ? ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 320,
                      maxHeight: 240,
                    ),
                    child: Image.memory(s.data!, fit: BoxFit.contain),
                  )
                : s.hasError
                ? const Text('Imagen no disponible')
                : const SizedBox(
                    width: 80,
                    height: 40,
                    child: LinearProgressIndicator(),
                  ),
          ),
        TextButton.icon(
          onPressed: busy ? null : open,
          icon: const Icon(Icons.download),
          label: Text(
            m['name'] as String? ?? 'Archivo',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) Text(error!),
      ],
    );
  }
}

class _AudioMessage extends StatefulWidget {
  const _AudioMessage({required this.message});
  final Map<String, dynamic> message;
  @override
  State<_AudioMessage> createState() => _AudioMessageState();
}

class _AudioMessageState extends State<_AudioMessage> {
  InlineAudio? audio;
  bool loading = false;

  @override
  void dispose() {
    audio?.dispose();
    super.dispose();
  }

  Future<void> toggle() async {
    if (loading) return;
    if (audio?.playing == true) {
      audio!.pause();
      return;
    }
    setState(() => loading = true);
    try {
      if (audio == null) {
        final bytes = await privateDownload('/chat/read', {
          'id': widget.message['attachmentId'],
        });
        if (!mounted) return;
        audio = InlineAudio(
          bytes,
          widget.message['mime'] as String? ?? 'audio/webm',
          () {
            if (mounted) setState(() {});
          },
        );
      }
      await audio!.play();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo reproducir el audio.')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String time(double seconds) {
    final value = seconds.floor();
    return '${value ~/ 60}:${(value % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final playing = audio?.playing == true;
    final duration =
        audio?.duration ??
        (widget.message['duration'] as num?)?.toDouble() ??
        0;
    final position = audio?.position ?? 0;
    return SizedBox(
      width: 235,
      child: Row(
        children: [
          IconButton(
            tooltip: playing ? 'Pausar audio' : 'Reproducir audio',
            onPressed: loading ? null : toggle,
            icon: loading
                ? const SizedBox.square(
                    dimension: 17,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(playing ? Icons.pause : Icons.play_arrow),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  value: duration > 0
                      ? (position / duration).clamp(0.0, 1.0)
                      : 0,
                ),
                const SizedBox(height: 3),
                Text(
                  '${time(position)} / ${time(duration)}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
