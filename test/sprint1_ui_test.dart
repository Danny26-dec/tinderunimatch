import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tinderunimatch/theme_store.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/settings_pages.dart';

void main() {
  test('Romantic Night predeterminado y elección manual persistente', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await ThemeStore.load(), true);
    await ThemeStore.save(false);
    expect(await ThemeStore.load(), false);
    await ThemeStore.save(true);
    expect(await ThemeStore.load(), true);
  });
  test('Paletas oficiales', () {
    expect(matchTheme(true).scaffoldBackgroundColor, const Color(0xFF181024));
    expect(matchTheme(true).colorScheme.onSurface, const Color(0xFFFCECF8));
    expect(matchTheme(false).colorScheme.primary, const Color(0xFFA13BAA));
    expect(matchTheme(false).colorScheme.onSurface, const Color(0xFF3E243C));
  });
  testWidgets('Cambio de contraseña valida antes de transmitir', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PasswordPage()));
    await tester.tap(find.text('Actualizar contraseña'));
    await tester.pump();
    expect(find.text('Introduce tu contraseña actual'), findsOneWidget);
    expect(find.text('Utiliza al menos 12 caracteres.'), findsOneWidget);
  });
  testWidgets(
    'Condiciones aprobadas y contacto pendiente sin publicar correos',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: matchTheme(true), home: const LegalPage()),
      );
      expect(find.textContaining('30 días'), findsOneWidget);
      expect(find.textContaining('12 meses'), findsOneWidget);
      expect(find.textContaining('@'), findsNothing);
      final contact = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      expect(contact.onPressed, isNull);
      expect(find.text('Formulario de contacto · pendiente'), findsOneWidget);
    },
  );
}
