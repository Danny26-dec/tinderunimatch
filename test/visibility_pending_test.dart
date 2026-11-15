import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/profile_repository.dart';
import 'package:tinderunimatch/student_home.dart';

// Deferred local repository: tests UI timing, never a production write.
class DeferredRepository implements ProfileRepository {
  int reads = 0, writes = 0;
  final pending = Completer<void>();
  @override
  Future<Map<String, dynamic>> read() async {
    reads++;
    return {
      'private': {'dob': '2000-01-01'},
      'public': {'firstName': 'Fixture', 'visible': false},
    };
  }

  @override
  Stream<Map<String, dynamic>> watch() => Stream.value({});
  @override
  Future<void> save(Map<String, dynamic> values) async {}
  @override
  Future<void> setVisible(bool value) {
    writes++;
    return pending.future;
  }
}

void main() {
  for (final dark in [false, true]) {
    for (final fail in [false, true]) {
      testWidgets(
        'Visibilidad diferida: guardado inmediato, sin duplicados ni recarga, oscuro=$dark fallo=$fail',
        (tester) async {
          final repo = DeferredRepository();
          int mediaBuilds = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ProfileEditor(
                    repository: repo,
                    mediaBuilder: (_, _) {
                      mediaBuilds++;
                      return const SizedBox();
                    },
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final previousBuilds = mediaBuilds;
          final toggle = find.byType(SwitchListTile);
          await tester.ensureVisible(toggle);
          final callback = tester.widget<SwitchListTile>(toggle).onChanged!;
          callback(true);
          await tester.pump();
          callback(true);
          await tester.pump();
          expect(repo.writes, 1);
          expect(tester.widget<SwitchListTile>(toggle).onChanged, isNull);
          expect(find.text('Guardando visibilidad…'), findsOneWidget);
          expect(find.byType(LinearProgressIndicator), findsOneWidget);
          expect(find.text('Perfil visible. Cambios guardados.'), findsNothing);
          expect(repo.reads, 1);
          expect(mediaBuilds, previousBuilds);
          if (fail) {
            repo.pending.completeError(StateError('Rechazo controlado'));
          } else {
            repo.pending.complete();
          }
          await tester.pumpAndSettle();
          expect(tester.widget<SwitchListTile>(toggle).value, !fail);
          expect(tester.widget<SwitchListTile>(toggle).onChanged, isNotNull);
          expect(find.text('Guardando visibilidad…'), findsNothing);
          expect(find.byType(LinearProgressIndicator), findsNothing);
          if (fail) {
            expect(
              find.textContaining('No se pudo guardar la visibilidad.'),
              findsOneWidget,
            );
          } else {
            expect(
              find.text('Perfil visible. Cambios guardados.'),
              findsOneWidget,
            );
          }
          expect(repo.reads, 1);
          expect(mediaBuilds, previousBuilds);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
