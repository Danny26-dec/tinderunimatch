import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tinderunimatch/firebase_options.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'SDK Web real: proyecto exclusivo, Auth y denegación de lectura privada sin sesión',
    () async {
      final app = await Firebase.initializeApp(
        name: 'matchu-sprint1-readonly-test',
        options: DefaultFirebaseOptions.web,
      );
      try {
        expect(app.options.projectId, 'base-af85d');
        final auth = FirebaseAuth.instanceFor(app: app);
        await auth.setPersistence(Persistence.NONE);
        expect(await auth.authStateChanges().first, isNull);
        await expectLater(
          FirebaseFirestore.instanceFor(app: app)
              .doc('profiles/sprint1-readonly-check')
              .get(const GetOptions(source: Source.server)),
          throwsA(
            isA<FirebaseException>().having(
              (e) => e.code,
              'code',
              'permission-denied',
            ),
          ),
        );
      } finally {
        await app.delete();
      }
    },
    skip: !kIsWeb,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
