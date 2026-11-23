import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_panel.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final root in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets(
        'Usuarios conserva su buscador propio y abre coincidencias exactas, root=$root dark=$dark',
        (t) async {
          await t.binding.setSurfaceSize(const Size(1000, 900));
          addTearDown(() => t.binding.setSurfaceSize(null));
          final queries = <String>[];
          await t.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: AdminPanel(
                    fullAdministration: root,
                    permissions: const {'users'},
                    request: (path, body) async {
                      if (path == '/admin/stage2/dashboard') {
                        return {
                          'counts': <String, dynamic>{},
                          'charts': <String, dynamic>{},
                        };
                      }
                      if (path == '/admin/stage2/students') {
                        queries.add(body['query'] ?? '');
                        return {
                          'items': body['query'] == 'Flores'
                              ? [
                                  {
                                    'id': 'isolated',
                                    'name': 'Ana Flores',
                                    'email': 'isolated@example.test',
                                    'status': 'active',
                                  },
                                ]
                              : [],
                          if (body['query'] == 'Flores') 'exactId': 'isolated',
                        };
                      }
                      if (path == '/admin/stage2/detail') {
                        return {
                          'student': {'name': 'Ana Flores'},
                          'sections': [
                            {
                              'title': 'DATOS PERSONALES',
                              'rows': [
                                {'label': 'Nombre', 'value': 'Ana'},
                              ],
                            },
                            {
                              'title': 'MATCHES',
                              'rows': [
                                {
                                  'label': 'Registro',
                                  'value': root
                                      ? 'Estudiante de control'
                                      : 'No tiene Matches.',
                                },
                              ],
                            },
                          ],
                        };
                      }
                      return {'items': []};
                    },
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('admin-global-user-search')),
            findsNothing,
          );
          if (root) {
            await t.tap(find.widgetWithText(ListTile, 'Usuarios'));
            await t.pumpAndSettle();
          }
          final field = find.byType(TextField);
          expect(field, findsOneWidget);
          await t.enterText(field, 'Flores');
          await t.tap(find.widgetWithText(FilledButton, 'Buscar'));
          await t.pumpAndSettle();
          expect(queries.last, 'Flores');
          expect(find.text('DATOS PERSONALES'), findsOneWidget);
          expect(find.text('Vista previa'), findsOneWidget);
          expect(find.text('Exportar PDF'), findsOneWidget);
          expect(
            find.text(root ? 'Estudiante de control' : 'No tiene Matches.'),
            findsOneWidget,
          );
          await t.tap(find.byType(BackButton));
          await t.pumpAndSettle();
          for (final label in [
            'Departamento',
            'Universidad',
            'Carrera',
            'Estado',
          ]) {
            expect(find.text(label), findsOneWidget);
          }
          expect(t.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Menú definitivo y confirmación de cierre de sesión', (t) async {
    await t.binding.setSurfaceSize(const Size(1100, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    int signOuts = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminPanel(
            fullAdministration: true,
            logout: () async => signOuts++,
            request: (path, body) async => {
              'counts': <String, dynamic>{},
              'charts': <String, dynamic>{},
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final menu = find.byWidgetPredicate(
      (widget) => widget is ListTile && widget.leading is Icon,
    );
    final names = t
        .widgetList<ListTile>(menu)
        .take(adminModules.length + 1)
        .map((tile) => (tile.title as Text).data);
    expect(names, [...adminModules, 'Cerrar sesión']);
    await t.tap(find.text('Cerrar sesión'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(signOuts, 0);
    await t.tap(find.text('Cerrar sesión'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await t.pumpAndSettle();
    expect(signOuts, 1);
  });
}
