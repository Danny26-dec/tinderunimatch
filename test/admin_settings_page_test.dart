import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_settings_page.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  testWidgets('Agrega por correo y revoca con motivo obligatorio', (
    tester,
  ) async {
    final calls = <(String, Map<String, dynamic>)>[];
    var active = true;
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
                        'id': 'admin',
                        'displayName': 'Administradora de prueba',
                        'email': 'admin@example.test',
                        'role': 'administrador',
                        'active': active,
                      },
                      {
                        'id': 'owner',
                        'displayName': 'Propietaria',
                        'email': 'owner@example.test',
                        'role': 'administrador',
                        'active': true,
                        'owner': true,
                      },
                    ],
                  };
                }
                if (path == '/staff/revoke') active = false;
                return {'ok': true};
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Agregar administrador'), findsNWidgets(2));
    expect(find.text('Propietaria'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Propietaria')).dy,
      lessThan(tester.getTopLeft(find.text('Administradora de prueba')).dy),
    );
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('Quitar'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'new@example.test');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Agregar administrador'),
    );
    await tester.pumpAndSettle();
    final grant = calls.singleWhere((call) => call.$1 == '/staff/grant');
    expect(grant.$2, {'email': 'new@example.test'});
    expect(find.text('Administrador agregado'), findsOneWidget);

    await tester.tap(find.text('Quitar'));
    await tester.pumpAndSettle();
    expect(find.text('Quitar administrador'), findsOneWidget);
    expect(
      find.text(
        '¿Está seguro de quitar los permisos administrativos de esta cuenta?',
      ),
      findsOneWidget,
    );
    final confirm = find.widgetWithText(FilledButton, 'Confirmar');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(
      find.byType(TextField).last,
      'Cambio de responsabilidades',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    final revoke = calls.singleWhere((call) => call.$1 == '/staff/revoke');
    expect(revoke.$2['email'], 'admin@example.test');
    expect(revoke.$2['reason'], 'Cambio de responsabilidades');
    expect(find.text('Permisos administrativos retirados'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El acceso completo protege la gestión de administradores', (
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
