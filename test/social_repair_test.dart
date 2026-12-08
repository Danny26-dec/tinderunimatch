import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tinderunimatch/preference_persistence.dart';
import 'package:tinderunimatch/social_pages.dart';
import 'package:tinderunimatch/sprint2_components.dart';
import 'package:tinderunimatch/match_theme.dart';

Map<String, dynamic> data(int n) => {
  'interests': ['Arte $n'],
  'hobbies': ['Lectura $n'],
  'careers': ['Medicina $n', 'Derecho'],
  'intentions': ['Amistad'],
  'zodiacSigns': ['Aries'],
  'minAge': 18,
  'maxAge': 90,
  'gender': 'Todos',
  'city': '',
  'filterCity': false,
  'showBirthday': true,
  'showZodiac': true,
  'locationConsent': false,
  'location': null,
  'radiusKm': 50,
};
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('20 cuentas: todas las opciones sobreviven a nueva instancia/sesión y están aisladas', () async {
    final db = <String, Map<String, dynamic>>{};
    for (var n = 0; n < 20; n++) {
      final uid = 'isolated-$n';
      Future<Map<String, dynamic>> api(String p, Map<String, dynamic> b) async {
        if (p.endsWith('/get')) return {'preferences': db[uid]};
        db[uid] = PreferencePersistence.clone(b);
        return {'ok': true};
      }

      final p = PreferencePersistence(uid, api);
      await p.read();
      p.update(data(n));
      expect(await p.flush(), true);
      final restored = PreferencePersistence(uid, api);
      expect(await restored.read(), data(n));
      expect(db[uid], data(n));
    }
    expect(db.length, 20);
  });
  test('ediciones durante petición conservan último snapshot completo, sin respuestas antiguas', () async {
    final first = Completer<void>();
    Map<String, dynamic>? remote;
    var writes = 0;
    Future<Map<String, dynamic>> api(String p, Map<String, dynamic> b) async {
      if (p.endsWith('/get')) return {'preferences': remote};
      writes++;
      if (writes == 1) await first.future;
      remote = PreferencePersistence.clone(b);
      return {'ok': true};
    }

    final p = PreferencePersistence('ordered', api);
    await p.read();
    p.update(data(1));
    await Future<void>.delayed(const Duration(milliseconds: 350));
    p.update(data(2));
    p.update(data(3));
    first.complete();
    expect(await p.flush(), true);
    expect(remote, data(3));
    expect(writes, 2);
    expect(p.pending, false);
  });
  test('fallo conserva borrador por UID tras recarga y reintenta sin vaciar Firebase', () async {
    var fail = true;
    Map<String, dynamic> remote = data(0);
    Future<Map<String, dynamic>> api(String p, Map<String, dynamic> b) async {
      if (p.endsWith('/get')) return {'preferences': remote};
      if (fail) throw Exception('Fallo aislado');
      remote = PreferencePersistence.clone(b);
      return {};
    }

    final p = PreferencePersistence('retry', api);
    await p.read();
    p.update(data(9));
    expect(await p.flush(), false);
    expect(remote, data(0));
    fail = false;
    final reloaded = PreferencePersistence('retry', api);
    expect(await reloaded.read(), data(9));
    expect(await reloaded.flush(), true);
    expect(remote, data(9));
    expect(
      (await SharedPreferences.getInstance()).containsKey(
        'matchu.preferenceDraft.retry',
      ),
      false,
    );
  });
  test('lectura fallida no habilita guardado de valores vacíos', () async {
    var writes = 0;
    final p = PreferencePersistence('failed', (path, b) async {
      if (path.endsWith('/get')) throw Exception('sin red');
      writes++;
      return {};
    });
    await expectLater(p.read(), throwsException);
    p.update(data(1));
    expect(writes, 0);
    expect(p.loaded, false);
  });
  for (final dark in [false, true]) {
    testWidgets(
      'selección sin Guardar persiste al navegar y reabrir; tema=$dark',
      (tester) async {
        Map<String, dynamic>? remote;
        final p = PreferencePersistence('widget-$dark', (path, b) async {
          if (path.endsWith('/get')) {
            return {'preferences': remote, 'birth': {}};
          }
          remote = PreferencePersistence.clone(b);
          return {};
        });
        Widget page(PreferencePersistence repo) => MaterialApp(
          theme: matchTheme(dark),
          home: PreferencesPage(
            persistence: repo,
            categoryValues: const {
              'interests': ['Arte'],
              'hobbies': ['Lectura'],
              'career': ['Medicina'],
              'intention': ['Amistad'],
            },
          ),
        );
        await tester.pumpWidget(page(p));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Agregar opciones (1)').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ActionChip, 'Arte'));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const MaterialApp(home: Text('Inicio')));
        expect(await p.flush(), true);
        expect(remote?['interests'], ['Arte']);
        await tester.pumpWidget(
          page(PreferencePersistence('widget-$dark', p.request)),
        );
        await tester.pumpAndSettle();
        expect(find.widgetWithText(InputChip, 'Arte'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets('radar animado usa mensaje de búsqueda real; tema=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: const Scaffold(body: SearchingStudentsRadar()),
        ),
      );
      expect(find.text('Buscando estudiantes compatibles...'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
