import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/incoming_interest_dialog.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('la solicitud muestra nombre, perfil y acciones, oscuro=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showIncomingInterest(
                  context,
                  fromUid: 'isolated-user',
                  name: 'Estudiante de prueba',
                ),
                child: const Text('Abrir solicitud'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('¡Le interesas a alguien!'), findsOneWidget);
      expect(find.text('Estudiante de prueba quiere conectar contigo'), findsOneWidget);
      expect(find.text('¿También te interesa?'), findsOneWidget);
      expect(find.text('Ver perfil'), findsOneWidget);
      expect(find.text('Pass'), findsOneWidget);
      expect(find.text('Match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
