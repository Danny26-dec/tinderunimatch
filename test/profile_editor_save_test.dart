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
    fields = {...fields, ...input};
  }

  @override
  Future<void> setVisible(bool visible) async {}
}

void main() {
  final catalog = {
    'department--cochabamba': {'label': 'Cochabamba', 'enabled': true},
    'department--la-paz': {'label': 'La Paz', 'enabled': true},
    'university--univalle': {
      'enabled': true,
      'label': 'Universidad Privada del Valle',
      'acronym': 'Univalle',
      'locations': {
        'cochabamba': ['Cochabamba'],
        'la-paz': ['La Paz'],
      },
    },
    'offering--univalle--cochabamba': {
      'enabled': true,
      'careers': {'medicina': 'Medicina'},
    },
    'offering--univalle--la-paz': {
      'enabled': true,
      'careers': {
        'medicina': 'Medicina',
        'odontologia': 'Odontología',
        'financiera': 'Ingeniería Financiera y de Riesgos',
        'biomedica': 'Ingeniería Biomédica',
      },
    },
  };
  Widget editor(FormFixtureRepository store, bool dark) => MaterialApp(
    theme: matchTheme(dark),
    home: Scaffold(
      body: SingleChildScrollView(
        child: ProfileEditor(
          key: UniqueKey(),
          repository: store,
          mediaBuilder: (_, _) => const SizedBox(),
          academicCatalog: Stream.value(catalog),
        ),
      ),
    ),
  );

  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey('own-$key')),
    matching: find.byType(DropdownButtonFormField<String>),
  );

  Future<void> choose(WidgetTester tester, String key, String value) async {
    await tester.ensureVisible(field(key));
    await tester.tap(field(key));
    await tester.pumpAndSettle();
    await tester.tap(find.text(value).last);
    await tester.pumpAndSettle();
  }

  for (final dark in [false, true]) {
    testWidgets('Catálogo dependiente conserva IDs en tema oscuro=$dark', (
      tester,
    ) async {
      final store = FormFixtureRepository();
      await tester.pumpWidget(editor(store, dark));
      await tester.pumpAndSettle();
      final today = DateTime.now().toUtc().subtract(const Duration(hours: 4));
      final age = find.text('Edad: ${today.year - 2000} años');
      expect(age, findsOneWidget);
      expect(find.text('Ciudad'), findsNothing);
      expect(find.text('¿En qué universidad estudias?'), findsWidgets);
      expect(
        find.descendant(
          of: field('university'),
          matching: find.byIcon(Icons.school_outlined),
        ),
        findsOneWidget,
      );
      await choose(tester, 'department', 'Cochabamba');
      await choose(
        tester,
        'university',
        'Universidad Privada del Valle (Univalle)',
      );
      await choose(tester, 'career', 'Medicina');
      final save = find.widgetWithText(FilledButton, 'Guardar perfil');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(store.writes, 1);
      expect(store.fields['city'], 'La Paz');
      expect(age, findsOneWidget);
      expect(store.fields['departmentId'], 'cochabamba');
      expect(store.fields['universityId'], 'univalle');
      expect(store.fields['careerId'], 'medicina');
      await tester.pumpWidget(editor(store, dark));
      await tester.pumpAndSettle();
      expect(age, findsOneWidget);
      expect(
        tester.state<FormFieldState<String>>(field('career')).value,
        'medicina',
      );
      await choose(tester, 'department', 'La Paz');
      expect(
        tester.state<FormFieldState<String>>(field('university')).value,
        isNull,
      );
      expect(
        tester.state<FormFieldState<String>>(field('career')).value,
        isNull,
      );
      await choose(
        tester,
        'university',
        'Universidad Privada del Valle (Univalle)',
      );
      await choose(tester, 'career', 'Ingeniería Financiera y de Riesgos');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(store.writes, 2);
      expect(store.fields['departmentId'], 'la-paz');
      expect(store.fields['universityId'], 'univalle');
      expect(store.fields['careerId'], 'financiera');
      expect(tester.takeException(), isNull);
    });
  }
}
