import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/profile_repository.dart';
import 'package:tinderunimatch/student_home.dart';

// Controlled UI repository only: not evidence of production Firebase writes.
class VisibilityFixture implements ProfileRepository {
  bool visible = false, reject = false;
  int calls = 0;
  @override
  Future<Map<String, dynamic>> read() async => {
    'private': {'dob': '2000-01-01'},
    'public': {
      'firstName': 'Fixture',
      'lastName': 'Local',
      'city': 'La Paz',
      'bio': 'Solo entorno controlado',
      'career': 'Medicina',
      'gender': 'Mujer',
      'semester': 2,
      'visible': visible,
    },
  };
  @override
  Stream<Map<String, dynamic>> watch() => Stream.value({});
  @override
  Future<void> save(Map<String, dynamic> fields) async {}
  @override
  Future<void> setVisible(bool value) async {
    calls++;
    if (reject) throw StateError('El perfil no cumple los requisitos');
    visible = value;
  }
}

void main() {
  for (final dark in [false, true]) {
    Widget screen(VisibilityFixture repo) => MaterialApp(
      theme: matchTheme(dark),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ProfileEditor(
            key: UniqueKey(),
            repository: repo,
            mediaBuilder: (_, _) => const SizedBox(),
          ),
        ),
      ),
    );
    testWidgets('HU-28: ciclo voluntario y recarga de pantalla, oscuro=$dark', (
      tester,
    ) async {
      final repo = VisibilityFixture();
      await tester.pumpWidget(screen(repo));
      await tester.pumpAndSettle();
      final toggle = find.byType(SwitchListTile);
      expect(tester.widget<SwitchListTile>(toggle).value, false);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(repo.calls, 1);
      expect(repo.visible, true);
      await tester.pumpWidget(screen(repo));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(toggle).value, true);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(repo.calls, 2);
      expect(repo.visible, false);
      await tester.pumpWidget(screen(repo));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(toggle).value, false);
      expect(tester.takeException(), isNull);
    });
    testWidgets('HU-28: rechazo no muestra activación ficticia, oscuro=$dark', (
      tester,
    ) async {
      final repo = VisibilityFixture()..reject = true;
      await tester.pumpWidget(screen(repo));
      await tester.pumpAndSettle();
      final toggle = find.byType(SwitchListTile);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(repo.calls, 1);
      expect(repo.visible, false);
      expect(tester.widget<SwitchListTile>(toggle).value, false);
      expect(
        find.textContaining('El perfil no cumple los requisitos'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
