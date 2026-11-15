// Dedicated browser entry point: no sign-in, writes, uploads or role changes.
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tinderunimatch/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String stage = 'initialization';
  bool passed = false;
  FirebaseApp? app;
  try {
    app = await Firebase.initializeApp(
      name: 'matchu-readonly-browser-check',
      options: DefaultFirebaseOptions.web,
    ).timeout(const Duration(seconds: 30));
    if (app.options.projectId != 'base-af85d') {
      throw StateError('Project guard');
    }
    stage = 'auth-state';
    final auth = FirebaseAuth.instanceFor(app: app);
    await auth
        .setPersistence(Persistence.NONE)
        .timeout(const Duration(seconds: 15));
    if (await auth.authStateChanges().first.timeout(
          const Duration(seconds: 15),
        ) !=
        null) {
      throw StateError('Expected signed out');
    }
    stage = 'firestore-denial';
    try {
      await FirebaseFirestore.instanceFor(app: app)
          .doc('profiles/sprint1-readonly-check')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 25));
      throw StateError('Private read unexpectedly allowed');
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
    }
    passed = true;
    debugPrint(
      'MATCHU_WEB_READONLY: PASS project=base-af85d auth=signed-out private-read=permission-denied writes=0',
    );
  } catch (_) {
    debugPrint('MATCHU_WEB_READONLY: INCOMPLETE stage=$stage writes=0');
  } finally {
    if (app != null) await app.delete();
  }
  runApp(
    MaterialApp(
      title: 'Comprobación Web de MatchU',
      home: Scaffold(
        body: Center(
          child: Text(
            passed
                ? 'Comprobación Web de solo lectura: aprobada'
                : 'Comprobación Web incompleta. Consulta el registro.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}
