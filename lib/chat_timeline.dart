import 'dart:async';

import 'chat_attachments.dart';
import 'backend.dart';
import 'browser_media_stub.dart'
    if (dart.library.js_interop) 'browser_media_web.dart';

import 'package:flutter/material.dart';

import 'match_theme.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'sprint2_components.dart';

class ChatTimeline extends StatefulWidget {
  const ChatTimeline({super.key, required this.matchId, required this.uid});
  final String matchId, uid;
  @override
  State<ChatTimeline> createState() => _ChatTimelineState();
}

class _ChatTimelineState extends State<ChatTimeline> {
  late final query = FirebaseFirestore.instance
      .collection('matches')
      .doc(widget.matchId)
      .collection('messages')
      .orderBy('createdAt', descending: true);
  late final stream = query.limit(100).snapshots();
  final cache = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
  final historySubscriptions =
      <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
  bool loading = false, hasMore = true, loadedOlder = false;
  String? error, ackedId, latestId;
  bool ackedRead = false, conversationActive = false;
  Timer? receiptTimer;
  @override
  void initState() {
    super.initState();
    receiptTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => acknowledge(),
    );
  }

  @override
  void dispose() {
    receiptTimer?.cancel();
    for (final subscription in historySubscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  void acknowledge() {
    if (!mounted || !conversationActive || latestId == null) return;
    final read =
        chatDocumentVisible() && (ModalRoute.of(context)?.isCurrent ?? false);
    if (ackedId == latestId && (!read || ackedRead)) return;
    ackedId = latestId;
    ackedRead = read;
    Backend.call('/chat/ack', {
      'matchId': widget.matchId,
      'messageId': latestId,
      'read': read,
    }).catchError((Object e) {
      if (mounted) {
        ackedId = null;
        ackedRead = false;
      }
      return <String, dynamic>{};
    });
  }

  late final matchStream = FirebaseFirestore.instance
      .doc('matches/${widget.matchId}')
      .snapshots();
  List<QueryDocumentSnapshot<Map<String, dynamic>>> ordered() =>
      cache.values.toList()..sort((a, b) {
        final x = a.data()['createdAt'] as Timestamp?,
            y = b.data()['createdAt'] as Timestamp?;
        final seconds = (y?.seconds ?? 0).compareTo(x?.seconds ?? 0);
        if (seconds != 0) return seconds;
        final nanos = (y?.nanoseconds ?? 0).compareTo(x?.nanoseconds ?? 0);
        return nanos != 0 ? nanos : b.id.compareTo(a.id);
      });
  Future<void> older() async {
    if (loading || cache.isEmpty) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final pageQuery = query.startAfterDocument(ordered().last).limit(100);
      final page = await pageQuery.get();
      if (mounted) {
        setState(() {
          for (final d in page.docs) {
            cache[d.id] = d;
          }
          loadedOlder = true;
          hasMore = page.size == 100;
        });
        historySubscriptions.add(
          pageQuery.snapshots().listen((snapshot) {
            if (!mounted) return;
            setState(() {
              for (final d in snapshot.docs) {
                cache[d.id] = d;
              }
            });
          }, onError: (Object _) {}),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = 'No se pudo cargar el historial. Reintenta.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> removeMessage(String id, String scope) async {
    if (scope == 'everyone') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Eliminar para todos?'),
          content: const Text('El contenido se retirará de la conversación.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }
    try {
      await Backend.call('/chat/delete', {
        'matchId': widget.matchId,
        'messageId': id,
        'scope': scope,
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo eliminar el mensaje.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: matchStream,
        builder: (ctx, m) => messages(context, m.data?.data() ?? {}),
      );
  Widget messages(
    BuildContext context,
    Map<String, dynamic> match,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: stream,
    builder: (context, s) {
      if (s.hasError) {
        cache.clear();
        return const Center(
          child: Text('Chat no disponible o conexión finalizada.'),
        );
      }
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      for (final d in s.data!.docs) {
        cache[d.id] = d;
      }
      final rows = ordered()
          .where(
            (row) => !(row.data()['hiddenBy'] as List? ?? const []).contains(
              widget.uid,
            ),
          )
          .toList();
      latestId = s.data!.docs.isEmpty ? null : s.data!.docs.first.id;
      conversationActive = match['active'] == true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        acknowledge();
      });

      final more = hasMore && (loadedOlder || s.data!.docs.length == 100);
      if (rows.isEmpty && !more) {
        return const Center(
          child: Text('¡Saluda! Este es el comienzo de una conversación.'),
        );
      }
      DateTime? date(int i) =>
          (rows[i].data()['createdAt'] as Timestamp?)?.toDate();
      return ListView.builder(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
        itemCount: rows.length + 1,
        itemBuilder: (context, index) {
          if (index == rows.length) {
            return Column(
              children: [
                if (error != null) Text(error!),
                if (more)
                  TextButton(
                    onPressed: loading ? null : older,
                    child: Text(
                      loading
                          ? 'Cargando historial…'
                          : 'Cargar mensajes anteriores',
                    ),
                  ),
              ],
            );
          }
          final m = rows[index].data(),
              removed = rows[index].data()['deletedForEveryoneAt'] != null,
              mine = m['senderUid'] == widget.uid,
              d = date(index),
              olderDate = index + 1 < rows.length ? date(index + 1) : null;
          final day = d == null ? null : chatDayLabel(d, DateTime.now());
          final separator =
              day != null &&
              (olderDate == null ||
                  chatDayLabel(olderDate, DateTime.now()) != day);
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          final ink = colors.onSurface;
          final sent = theme.brightness == Brightness.dark
              ? Color.lerp(MatchColors.nightCard, MatchColors.plum, .45)!
              : MatchColors.pink;
          return Column(
            children: [
              if (separator)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Chip(
                    label: Text(day),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              Align(
                alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width < 600
                        ? MediaQuery.sizeOf(context).width * .8
                        : 460,
                  ),
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: mine ? sent : colors.surface,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(15),
                      topRight: const Radius.circular(15),
                      bottomLeft: Radius.circular(mine ? 15 : 5),
                      bottomRight: Radius.circular(mine ? 5 : 15),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (removed)
                        Text(
                          mine
                              ? 'Eliminaste este mensaje'
                              : 'Este mensaje fue eliminado',
                          style: TextStyle(
                            color: ink,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      else if (m['attachmentId'] != null ||
                          m['attachmentRemoved'] == true)
                        ChatAttachmentBubble(
                          key: ValueKey(rows[index].id),
                          message: m,
                        )
                      else
                        Text(
                          m['text'] ?? '',
                          style: theme.textTheme.bodyMedium,
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            d == null
                                ? ''
                                : TimeOfDay.fromDateTime(boliviaChatTime(d))
                                      .format(context),
                            style: TextStyle(fontSize: 11, color: ink),
                          ),
                          if (mine && !removed)
                            Builder(
                              builder: (ctx) {
                                final other = (match['members'] as List? ?? [])
                                    .where((x) => x != widget.uid)
                                    .firstOrNull;
                                final receipt =
                                    (match['receipts'] as Map?)?[other] as Map?;
                                final stamp = m['createdAt'] as Timestamp?;
                                final read =
                                        receipt?['readThrough'] as Timestamp?,
                                    delivered =
                                        receipt?['deliveredThrough']
                                            as Timestamp?;
                                final seen =
                                        stamp != null &&
                                        read != null &&
                                        read.compareTo(stamp) >= 0,
                                    got =
                                        stamp != null &&
                                        delivered != null &&
                                        delivered.compareTo(stamp) >= 0;
                                return Tooltip(
                                  message: seen
                                      ? 'Leído'
                                      : got
                                      ? 'Entregado'
                                      : 'Enviado',
                                  child: Icon(
                                    got || seen ? Icons.done_all : Icons.done,
                                    size: 16,
                                    color: seen
                                        ? Theme.of(context).colorScheme.primary
                                        : ink,
                                  ),
                                );
                              },
                            ),
                          if (conversationActive ||
                              match['deletedParticipant'] == true)
                            PopupMenuButton<String>(
                              tooltip: 'Opciones del mensaje',
                              icon: const Icon(Icons.more_horiz, size: 16),
                              padding: EdgeInsets.zero,
                              style: IconButton.styleFrom(
                                minimumSize: const Size(36, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onSelected: (scope) =>
                                  removeMessage(rows[index].id, scope),
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'me',
                                  child: Text('Eliminar para mí'),
                                ),
                                if (mine && !removed && conversationActive)
                                  const PopupMenuItem(
                                    value: 'everyone',
                                    child: Text('Eliminar para todos'),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
