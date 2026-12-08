import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_settings_page.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  testWidgets('Busca, añade y quita administradores sin borrar la cuenta', (
    tester,
  ) async {
    final calls = <(String, Map<String, dynamic>)>[];
    var foundAdministrator = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: matchTheme(false),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AdminSettingsPage(
              fullAdministration: true,
              request: (path, data) async {
                calls.add((path, data));
                if (path == '/staff/list') {
                  return {
                    'items': [
                      {
                        'id': 'owner',
                        'email': 'owner@example.test',
                        'role': 'administrador',
                        'active': true,
                        'owner': true,
                      },
                      {
                        'id': 'retired',
                        'email': 'user@example.test',
                        'role': 'estudiante',
                        'active': false,
                      },
                    ],
                  };
                }
                if (path == '/staff/lookup') {
                  return {
                    'account': {
                      'email': 'user@example.test',
                      'displayName': 'Usuario de prueba',
                      'emailVerified': true,
                      'disabled': false,
                      'active': true,
                      'administrator': foundAdministrator,
                      'owner': false,
                    },
                  };
                }
                if (path == '/staff/grant') foundAdministrator = true;
                if (path == '/staff/revoke') foundAdministrator = false;
                return {'ok': true};
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('owner@example.test'), findsOneWidget);
    expect(find.text('user@example.test'), findsNothing);

    await tester.enterText(find.byType(TextField), 'user@example.test');
    await tester.tap(find.byTooltip('Buscar cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Usuario de prueba'), findsOneWidget);
    await tester.tap(find.text('Añadir Administrador'));
    await tester.pumpAndSettle();
    expect(calls.any((call) => call.$1 == '/staff/grant'), isTrue);
    final grant = calls.lastWhere((call) => call.$1 == '/staff/grant');
    expect(grant.$2['role'], 'administrador');
    expect(grant.$2['permissions'], ['team']);

    await tester.enterText(find.byType(TextField), 'user@example.test');
    await tester.tap(find.byTooltip('Buscar cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar permisos'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('conservará su cuenta como Usuario'),
      findsOneWidget,
    );
    expect(find.textContaining('No se eliminarán sus datos.'), findsOneWidget);
    await tester.tap(find.text('Quitar permisos').last);
    await tester.pumpAndSettle();
    expect(calls.any((call) => call.$1 == '/staff/revoke'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El acceso completo protege la sección de administradores', (
    tester,
  ) async {
    var called = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminSettingsPage(
            fullAdministration: false,
            request: (_, _) async {
              called = true;
              return {};
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('requiere acceso completo'), findsOneWidget);
    expect(called, isFalse);
  });
}
