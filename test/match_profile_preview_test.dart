import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/profile_preview.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('La vista pública muestra los datos permitidos, oscuro=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PublicProfileCard(
                profile: const {
                  'firstName': 'Ana',
                  'age': 21,
                  'university': 'Universidad de prueba',
                  'career': 'Medicina',
                  'interests': ['Arte'],
                  'careersOfInterest': ['Arquitectura'],
                  'intentions': ['Amistad'],
                  'hobbies': ['Lectura'],
                  'bio': 'Me gusta conocer lugares nuevos.',
                  'email': 'privado@example.test',
                  'dob': '2005-01-01',
                },
                photos: const [],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Ana, 21 años'), findsOneWidget);
      expect(find.text('Universidad de prueba'), findsOneWidget);
      expect(find.text('Medicina'), findsOneWidget);
      expect(find.text('Interés · Arte'), findsOneWidget);
      expect(find.text('Carrera de interés · Arquitectura'), findsOneWidget);
      expect(find.text('Busca · Amistad'), findsOneWidget);
      expect(find.text('Lectura'), findsOneWidget);
      expect(find.text('Me gusta conocer lugares nuevos.'), findsOneWidget);
      expect(find.text('privado@example.test'), findsNothing);
      expect(find.text('2005-01-01'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
