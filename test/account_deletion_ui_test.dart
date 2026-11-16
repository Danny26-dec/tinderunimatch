import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/account_deletion_page.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'Eliminación explícita, contraseña oculta y validación ${dark ? 'oscuro' : 'claro'}',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: const AccountDeletionPage(),
          ),
        );
        expect(
          tester.widget<TextField>(find.byType(TextField).first).obscureText,
          true,
        );
        await tester.ensureVisible(find.text('Confirmar eliminación'));
        await tester.tap(find.text('Confirmar eliminación'));
        await tester.pump();
        expect(
          find.text('Introduce tu contraseña y escribe ELIMINAR MI CUENTA.'),
          findsOneWidget,
        );
        expect(find.text('Consultar estado de eliminación'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
