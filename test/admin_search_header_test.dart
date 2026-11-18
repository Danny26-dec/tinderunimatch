import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_panel.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final root in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets(
        'Buscador superior derecho abre Usuarios y transmite apellido, root=$root dark=$dark',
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
                    superadmin: root,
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
          final field = find.byKey(const Key('admin-global-user-search'));
          expect(field, findsOneWidget);
          expect(t.getTopLeft(field).dx, greaterThan(500));
          await t.enterText(field, 'Flores');
          await t.tap(find.byTooltip('Buscar usuarios'));
          await t.pumpAndSettle();
          expect(queries.last, 'Flores');
          expect(find.text('Ana Flores'), findsOneWidget);
          expect(
            find.byKey(const Key('admin-global-user-search')),
            findsOneWidget,
          );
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
            superadmin: true,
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
        .take(9)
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
