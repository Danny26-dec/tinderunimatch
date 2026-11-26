import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

bool hasUnreadChat(Map<String, dynamic> match, String uid) {
  final received = (match['lastReceivedAt'] as Map?)?[uid];
  final receipt = (match['receipts'] as Map?)?[uid] as Map?;
  final read = receipt?['readThrough'];
  return match['active'] == true &&
      received is Timestamp &&
      (read is! Timestamp || received.compareTo(read) > 0);
}

class SocialUnreadDot extends StatelessWidget {
  const SocialUnreadDot({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Sin leer',
    child: SizedBox.square(
      dimension: 8,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF24B65A),
          shape: BoxShape.circle,
          border: Border.all(color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
    ),
  );
}

class SocialTabIcon extends StatelessWidget {
  const SocialTabIcon({super.key, required this.icon, required this.unread});

  final IconData icon;
  final bool unread;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Icon(icon),
      if (unread)
        const Positioned(top: -2, right: -2, child: SocialUnreadDot()),
    ],
  );
}
