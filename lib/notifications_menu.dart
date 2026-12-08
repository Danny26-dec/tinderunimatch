import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'incoming_interest_dialog.dart';

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.unread,
    this.date,
    this.type = '',
    this.entityId = '',
    this.responded = false,
  });
  final String id, title, message, type, entityId;
  final bool unread, responded;
  final DateTime? date;
  factory NotificationItem.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data(), timestamp = data['createdAt'];
    return NotificationItem(
      id: doc.id,
      title: data['title'] ?? 'Actualización de cuenta',
      message: data['body'] ?? '',
      unread: data['readAt'] == null,
      date: timestamp is Timestamp ? timestamp.toDate() : null,
      type: data['type'] ?? '',
      entityId: data['entityId'] ?? '',
      responded: data['respondedAt'] != null,
    );
  }
}

String notificationDate(DateTime? date) {
  if (date == null) return 'Fecha pendiente';
  final d = date.toUtc().subtract(const Duration(hours: 4));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} · ${two(d.hour)}:${two(d.minute)}';
}

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key, required this.uid});
  final String uid;
  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  // Same recipient restriction and readAt write as the existing notifications.
  // Keep all recipient items in the stream so older unread items also light the dot.
  late final stream = FirebaseFirestore.instance
      .collection('notifications')
      .where('recipientUid', isEqualTo: widget.uid)
      .snapshots();
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: stream,
    builder: (context, s) => NotificationsMenu(
      items:
          s.data?.docs.map(NotificationItem.fromDocument).toList() ?? const [],
      loading: !s.hasData && !s.hasError,
      error: s.hasError ? 'No se pudieron cargar las notificaciones.' : null,
      onInterest: (item) async {
        if (item.entityId.isEmpty || item.responded) return;
        await readNotification(item);
        if (!context.mounted) return;
        await showIncomingInterest(
          context,
          fromUid: item.entityId,
          name: item.message.split(' quiere conectar contigo').first,
        );
      },
      onRead: (item) => FirebaseFirestore.instance
          .doc('notifications/${item.id}')
          .update({'readAt': FieldValue.serverTimestamp()}),
    ),
  );

  Future<void> readNotification(NotificationItem item) async {
    if (item.unread) {
      await FirebaseFirestore.instance
          .doc('notifications/${item.id}')
          .update({'readAt': FieldValue.serverTimestamp()});
    }
  }
}

/// Presentation only: reads are acknowledged through the existing readAt update.
class NotificationsMenu extends StatefulWidget {
  const NotificationsMenu({
    super.key,
    required this.items,
    required this.onRead,
    this.onInterest,
    this.loading = false,
    this.error,
  });
  final List<NotificationItem> items;
  final Future<void> Function(NotificationItem) onRead;
  final Future<void> Function(NotificationItem)? onInterest;
  final bool loading;
  final String? error;
  @override
  State<NotificationsMenu> createState() => _NotificationsMenuState();
}

class _NotificationsMenuState extends State<NotificationsMenu> {
  final controller = MenuController();
  final scroll = ScrollController();
  final reading = <String>{};
  String? writeError;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> read(NotificationItem item) async {
    if (!item.unread || reading.contains(item.id)) return;
    setState(() {
      reading.add(item.id);
      writeError = null;
    });
    try {
      await widget.onRead(item);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              writeError = 'No se pudo marcar como leída. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => reading.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context),
        colors = Theme.of(context).colorScheme;
    final width = math.min(360.0, math.max(200.0, size.width - 24));
    final maxHeight = math.min(
      420.0,
      math.max(140.0, size.height - MediaQuery.paddingOf(context).top - 100),
    );
    final items = [...widget.items]
      ..sort(
        (a, b) => (b.date ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(
          a.date ?? DateTime.fromMillisecondsSinceEpoch(0),
        ),
      );
    final height = math.min(
      maxHeight,
      widget.loading || widget.error != null || items.isEmpty
          ? 152.0
          : 60.0 + items.length * 134.0,
    );
    return MenuAnchor(
      controller: controller,
      consumeOutsideTap: true,
      alignmentOffset: Offset(-width - 4, 6),
      style: MenuStyle(
        alignment: Alignment.bottomRight,
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        backgroundColor: WidgetStatePropertyAll(colors.surface),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        elevation: const WidgetStatePropertyAll(8),
      ),
      menuChildren: [
        SizedBox(
          key: const ValueKey('notifications-panel'),
          width: width,
          height: height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 4,
                  top: 4,
                  bottom: 4,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Notificaciones',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar notificaciones',
                      visualDensity: VisualDensity.compact,
                      onPressed: controller.close,
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colors.outlineVariant),
              Expanded(
                child: widget.loading
                    ? const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : widget.error != null
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(widget.error!),
                      )
                    : items.isEmpty
                    ? const Center(child: Text('No tienes notificaciones.'))
                    : Scrollbar(
                        controller: scroll,
                        child: ListView.separated(
                          controller: scroll,
                          primary: false,
                          key: const ValueKey('notifications-list'),
                          padding: EdgeInsets.zero,
                          itemCount: items.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: colors.outlineVariant.withValues(alpha: 0.4),
                          ),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final icon = item.type == 'verification'
                                ? (item.title.toLowerCase().contains('aprob')
                                      ? Icons.verified_outlined
                                      : Icons.badge_outlined)
                                : Icons.notifications_none;
                            return Semantics(
                              label: item.unread
                                  ? 'Notificación sin leer'
                                  : 'Notificación leída',
                              child: Material(
                                color: item.unread
                                    ? colors.primaryContainer.withValues(
                                        alpha: 0.35,
                                      )
                                    : colors.surface,
                                child: InkWell(
                                  onTap: () async {
                                    if (item.type == 'interest' &&
                                        widget.onInterest != null) {
                                      await widget.onInterest!(item);
                                    } else {
                                      await read(item);
                                    }
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 2,
                                            right: 10,
                                          ),
                                          child: Icon(
                                            icon,
                                            size: 22,
                                            color: colors.primary,
                                          ),
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.title,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      fontWeight: item.unread
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                item.message,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                              const SizedBox(height: 6),
                                              Tooltip(
                                                message: 'Fecha y hora de Bolivia (UTC−4)',
                                                child: Text(
                                                  notificationDate(item.date),
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: colors
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (item.unread)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              left: 8,
                                              top: 6,
                                            ),
                                            child: Icon(
                                              Icons.circle,
                                              size: 7,
                                              color: colors.primary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
              if (writeError != null)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    writeError!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: 'Notificaciones',
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_outlined),
            if (widget.items.any((n) => n.unread))
              Positioned(
                top: -2,
                right: -2,
                child: Semantics(
                  label: 'Hay notificaciones sin leer',
                  child: Container(
                    key: const ValueKey('notifications-unread-dot'),
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE53935),
                      border: Border.all(color: colors.surface, width: 1.5),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
