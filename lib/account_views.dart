import 'match_visuals.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'backend.dart';
import 'admin_panel.dart';
import 'match_theme.dart';
import 'student_home.dart';

Set<String> allowedViews(Map<String, dynamic> claims, bool verified) {
  final views = <String>{'estudiante'};
  if (!verified) return views;
  if (claims['role'] == 'administrador') {
    views.add('administrador');
  }
  return views;
}

class AccountViews extends StatefulWidget {
  const AccountViews({super.key, required this.user, this.onViewChanged});
  final User user;
  final void Function(String view, bool canManageAdministrators)? onViewChanged;
  @override
  State<AccountViews> createState() => _AccountViewsState();
}

class _AccountViewsState extends State<AccountViews> {
  String selected = 'estudiante';
  late Future<Map<String, dynamic>> session;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? staffChanges;
  String? staffSignature;
  Future<Uint8List?>? adminPhoto;

  Future<Uint8List?> loadAdminPhoto() async {
    final photos = await Backend.call('/media/photos');
    final items = (photos['items'] as List? ?? []).whereType<Map>();
    if (items.isEmpty) return null;
    final photo = items.firstWhere(
      (item) => item['main'] == true,
      orElse: () => items.first,
    );
    return Backend.image('/media/photo-bytes', {'id': photo['id']});
  }

  Future<Map<String, dynamic>> monitoredRefresh() {
    final result = refresh();
    result.ignore();
    return result;
  }

  Future<Map<String, dynamic>> refresh() async {
    try {
      await widget.user.getIdToken(true);
    } on FirebaseAuthException {
      throw const ApiException(
        'Tu sesión ya no es válida. Vuelve a iniciar sesión.',
      );
    }
    return Backend.call('/session');
  }

  @override
  void initState() {
    super.initState();
    session = monitoredRefresh();
    staffChanges = FirebaseFirestore.instance
        .doc('staff/${widget.user.uid}')
        .snapshots()
        .listen(
          (snapshot) {
            final data = snapshot.data() ?? {};
            final signature = jsonEncode({
              'active': data['active'],
              'role': data['role'],
              'permissions': data['permissions'],
              'version': data['accessVersion'],
              'owner': data['owner'],
              'fullAdministration': data['fullAdministration'],
            });
            final previous = staffSignature;
            staffSignature = signature;
            if (previous != null && previous != signature && mounted) {
              setState(() {
                selected = 'estudiante';
                session = monitoredRefresh();
              });
              widget.onViewChanged?.call('estudiante', false);
            }
          },
          onError: (Object error) {
            if (mounted) {
              setState(() {
                selected = 'estudiante';
                session = monitoredRefresh();
              });
              widget.onViewChanged?.call('estudiante', false);
            }
          },
        );
  }

  @override
  void dispose() {
    staffChanges?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: session,
    builder: (context, s) {
      if (s.hasError) {
        return Column(
          children: [
            Text('${s.error}'),
            TextButton(
              onPressed: () => setState(() {
                session = monitoredRefresh();
              }),
              child: const Text('Reintentar conexión segura'),
            ),
          ],
        );
      }
      if (s.connectionState != ConnectionState.done || !s.hasData) {
        return const LinearProgressIndicator();
      }
      final views = allowedViews(s.data!, widget.user.emailVerified);
      final current = views.contains(selected) ? selected : 'estudiante';
      return MatchPageBackground(
        administration: current == 'administrador',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (views.length > 1)
                    Flexible(
                      child: CompactDropdown<String>(
                        key: ValueKey(current),
                        initialValue: current,
                        decoration: const InputDecoration(
                          labelText: 'Vista de la cuenta',
                        ),
                        items: views
                            .map(
                              (v) => DropdownMenuItem(
                                value: v,
                                child: Text(switch (v) {
                                  'administrador' => 'Administrador',
                                  _ => 'Usuario',
                                }),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => selected = v);
                          widget.onViewChanged?.call(
                            v,
                            v == 'administrador' &&
                                s.data!['fullAdministration'] == true,
                          );
                        },
                      ),
                    ),
                  IconButton(
                    tooltip: 'Actualizar permisos',
                    onPressed: () => setState(() {
                      session = monitoredRefresh();
                    }),
                    icon: const Icon(Icons.refresh, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: current == 'estudiante'
                  ? StudentHome(key: ValueKey(widget.user.uid))
                  : Theme(
                      data: matchTheme(
                        Theme.of(context).brightness == Brightness.dark,
                        administration: true,
                      ),
                      child: AdminPanel(
                        key: ValueKey(current),
                        fullAdministration:
                            s.data!['fullAdministration'] == true,
                        adminName:
                            s.data!['adminName'] as String? ??
                            widget.user.displayName,
                        adminPhoto: adminPhoto ??= loadAdminPhoto(),
                        permissions: Set<String>.from(
                          s.data!['permissions'] ?? [],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      );
    },
  );
}
