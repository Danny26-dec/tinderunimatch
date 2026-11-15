import 'match_visuals.dart';

import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'backend.dart';
import 'admin_panel.dart';
import 'student_home.dart';

Set<String> allowedViews(Map<String, dynamic> claims, bool verified) {
  final views = <String>{'estudiante'};
  if (!verified) return views;
  if (['administrador', 'superadministrador'].contains(claims['role'])) {
    views.add('administrador');
  }
  if (claims['role'] == 'superadministrador') views.add('superadministrador');
  return views;
}

class AccountViews extends StatefulWidget {
  const AccountViews({super.key, required this.user});
  final User user;
  @override
  State<AccountViews> createState() => _AccountViewsState();
}

class _AccountViewsState extends State<AccountViews> {
  String selected = 'estudiante';
  late Future<Map<String, dynamic>> session;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? staffChanges;
  String? staffSignature;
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
            });
            final previous = staffSignature;
            staffSignature = signature;
            if (previous != null && previous != signature && mounted) {
              setState(() {
                selected = 'estudiante';
                session = monitoredRefresh();
              });
            }
          },
          onError: (Object error) {
            if (mounted) {
              setState(() {
                selected = 'estudiante';
                session = monitoredRefresh();
              });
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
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
                              'superadministrador' => 'Superadministrador',
                              _ => 'Estudiante',
                            }),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => selected = v!),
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
          const SizedBox(height: 16),
          Expanded(
            child: current == 'estudiante'
                ? StudentHome(key: ValueKey(widget.user.uid))
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: AdminPanel(
                      key: ValueKey(current),
                      superadmin: current == 'superadministrador',
                      permissions: Set<String>.from(
                        s.data!['permissions'] ?? [],
                      ),
                    ),
                  ),
          ),
        ],
      );
    },
  );
}
