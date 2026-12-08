import 'package:flutter/material.dart';

import 'backend.dart';
import 'social_pages.dart' show DiscoveredCard;

Future<String?> showIncomingInterest(
  BuildContext context, {
  required String fromUid,
  required String name,
}) => showDialog<String>(
  context: context,
  builder: (_) => _IncomingInterestDialog(fromUid: fromUid, name: name),
);

class _IncomingInterestDialog extends StatefulWidget {
  const _IncomingInterestDialog({required this.fromUid, required this.name});
  final String fromUid, name;

  @override
  State<_IncomingInterestDialog> createState() =>
      _IncomingInterestDialogState();
}

class _IncomingInterestDialogState extends State<_IncomingInterestDialog> {
  Map<String, dynamic>? profile;
  bool loadingProfile = false, responding = false;
  String? profileError;

  Future<void> loadProfile() async {
    if (loadingProfile || profile != null) return;
    setState(() {
      loadingProfile = true;
      profileError = null;
    });
    try {
      final result = await Backend.call('/social/profile', {
        'uid': widget.fromUid,
      });
      if (mounted) {
        setState(() => profile = Map<String, dynamic>.from(result['profile']));
      }
    } catch (_) {
      if (mounted) setState(() => profileError = 'No se pudo cargar el perfil.');
    } finally {
      if (mounted) setState(() => loadingProfile = false);
    }
  }

  Future<void> respond(String action) async {
    if (responding) return;
    setState(() => responding = true);
    try {
      await Backend.call('/social/respond', {
        'uid': widget.fromUid,
        'action': action,
      });
      if (mounted) Navigator.pop(context, action);
    } catch (_) {
      if (mounted) {
        setState(() => responding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo responder. Inténtalo de nuevo.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¡Le interesas a alguien!'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${widget.name} quiere conectar contigo'),
            const SizedBox(height: 8),
            const Text('¿También te interesa?'),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: loadingProfile ? null : loadProfile,
              icon: const Icon(Icons.person_outline),
              label: const Text('Ver perfil'),
            ),
            if (loadingProfile)
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
            if (profileError != null) Text(profileError!),
            if (profile != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: SingleChildScrollView(
                  child: DiscoveredCard(profile: profile!),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: responding ? null : () => respond('pass'),
        child: const Text('Pass'),
      ),
      FilledButton(
        onPressed: responding ? null : () => respond('match'),
        child: responding
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Match'),
      ),
    ],
  );
}
