import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class VerificationStatus extends StatelessWidget {
  const VerificationStatus({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Text('Inicia sesión para consultar tu verificación.');
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.doc('profiles/$uid').snapshots(),
      builder: (context, profile) {
        if (profile.hasError) {
          return const Text('No se pudo consultar el estado del carnet.');
        }
        if (!profile.hasData) return const LinearProgressIndicator();
        final id = profile.data!.data()?['latestVerificationId'] as String?;
        if (id == null) {
          return const Text('Estado: sin enviar');
        }
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          key: ValueKey(id),
          stream: FirebaseFirestore.instance
              .doc('verificationRequests/$id')
              .snapshots(),
          builder: (context, request) {
            if (request.hasError) {
              return const Text(
                'No se pudo consultar la solicitud de verificación.',
              );
            }
            if (!request.hasData) return const LinearProgressIndicator();
            final latest = request.data!.data();
            if (latest == null) {
              return const Text(
                'La solicitud no está disponible. Actualiza tu perfil.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estado: ${{'pending': 'Pendiente de revisión', 'approved': 'Aprobado', 'rejected': 'Rechazado'}[latest['status']] ?? 'No disponible'}',
                ),
                if (latest['status'] == 'rejected')
                  Text(
                    'Motivo: ${latest['reason'] ?? 'Consulta con el equipo'}',
                  ),
                if (latest['status'] == 'rejected')
                  const Text(
                    'Puedes reenviar una nueva evidencia desde esta pantalla.',
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
