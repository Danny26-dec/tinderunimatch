import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/profile_repository.dart';
import 'package:tinderunimatch/student_home.dart';

// Isolated form regression. This repository never connects to Firebase.
class FormFixtureRepository implements ProfileRepository {
  int writes = 0;
  Map<String, dynamic> fields = {
    'firstName': 'Fixture',
    'lastName': 'Local',
    'city': 'La Paz',
    'bio': 'Solo formulario aislado',
    'career': 'Medicina',
    'gender': 'Mujer',
    'semester': 2,
  };
  @override
  Future<Map<String, dynamic>> read() async => {
    'private': {'dob': '2000-01-01'},
    'public': Map<String, dynamic>.from(fields),
  };
  @override
  Stream<Map<String, dynamic>> watch() => Stream.value(fields);
  @override
  Future<void> save(Map<String, dynamic> input) async {
    writes++;
    fields = {...input};
  }

  @override
  Future<void> setVisible(bool visible) async {}
}

void main() {
  Widget editor(FormFixtureRepository store) => MaterialApp(
    theme: matchTheme(true),
    home: Scaffold(
      body: SingleChildScrollView(
        child: ProfileEditor(
          key: UniqueKey(),
          repository: store,
          mediaBuilder: (_, _) => const SizedBox(),
        ),
      ),
    ),
  );
  Finder careerField() => find.byKey(const ValueKey('own-career'));
  testWidgets(
    'Guardar perfil persiste carrera libre y la recupera al recrear la pantalla',
    (tester) async {
      final store = FormFixtureRepository();
      await tester.pumpWidget(editor(store));
      await tester.pumpAndSettle();
      await tester.ensureVisible(careerField());
      await tester.enterText(careerField(), 'Arte y Diseño');
      final save = find.widgetWithText(FilledButton, 'Guardar perfil');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(store.writes, 1);
      expect(store.fields['career'], 'Arte y Diseño');
      expect(store.fields['careerId'], isNull);
      await tester.pumpWidget(editor(store));
      await tester.pumpAndSettle();
      final field = tester.widget<TextFormField>(careerField());
      expect(field.controller!.text, 'Arte y Diseño');
      expect(find.text('Vista previa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Otros no se guarda como carrera propia', (tester) async {
    final store = FormFixtureRepository();
    await tester.pumpWidget(editor(store));
    await tester.pumpAndSettle();
    await tester.ensureVisible(careerField());
    await tester.enterText(careerField(), 'Otros');
    final save = find.widgetWithText(FilledButton, 'Guardar perfil');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.writes, 0);
    expect(
      find.text('Escribe tu carrera, sin utilizar Otros.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Universidad con pregunta e icono, texto libre y persistencia independiente de carrera',
    (tester) async {
      final store = FormFixtureRepository();
      await tester.pumpWidget(editor(store));
      await tester.pumpAndSettle();
      final uni = find.byKey(const ValueKey('own-university'));
      expect(uni, findsOneWidget);
      expect(find.text('¿En qué universidad estudias?'), findsWidgets);
      expect(
        find.descendant(of: uni, matching: find.byIcon(Icons.school_outlined)),
        findsOneWidget,
      );
      await tester.ensureVisible(uni);
      await tester.enterText(uni, 'Universidad de prueba aislada');
      final save = find.widgetWithText(FilledButton, 'Guardar perfil');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(store.fields['university'], 'Universidad de prueba aislada');
      expect(store.fields['career'], 'Medicina');
      await tester.pumpWidget(editor(store));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('own-university')))
            .controller!
            .text,
        'Universidad de prueba aislada',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
