import 'package:flutter/material.dart';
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
  bool loading = false, hasMore = true, loadedOlder = false;
  String? error;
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
      final page = await query
          .startAfterDocument(ordered().last)
          .limit(100)
          .get();
      if (mounted) {
        setState(() {
          for (final d in page.docs) {
            cache[d.id] = d;
          }
          loadedOlder = true;
          hasMore = page.size == 100;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = 'No se pudo cargar el historial. Reintenta.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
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
      final rows = ordered();
      if (rows.isEmpty) {
        return const Center(
          child: Text('¡Saluda! Este es el comienzo de una conversación.'),
        );
      }
      final more = hasMore && (loadedOlder || s.data!.docs.length == 100);
      DateTime? date(int i) =>
          (rows[i].data()['createdAt'] as Timestamp?)?.toDate();
      return ListView.builder(
        reverse: true,
        padding: const EdgeInsets.all(14),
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
              mine = m['senderUid'] == widget.uid,
              d = date(index),
              olderDate = index + 1 < rows.length ? date(index + 1) : null;
          final day = d == null ? null : chatDayLabel(d, DateTime.now());
          final separator =
              day != null &&
              (olderDate == null ||
                  chatDayLabel(olderDate, DateTime.now()) != day);
          final colors = Theme.of(context).colorScheme,
              ink = mine ? colors.onPrimaryContainer : colors.onSurface;
          return Column(
            children: [
              if (separator)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Chip(label: Text(day)),
                ),
              Align(
                alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width < 600
                        ? MediaQuery.sizeOf(context).width * .8
                        : 460,
                  ),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: mine ? colors.primaryContainer : colors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(m['text'] ?? '', style: TextStyle(color: ink)),
                      const SizedBox(height: 4),
                      Text(
                        d == null
                            ? 'Fecha no disponible'
                            : TimeOfDay.fromDateTime(d.toLocal())
                                  .format(context),
                        style: TextStyle(fontSize: 11, color: ink),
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
