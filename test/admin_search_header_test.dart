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
                      if (path == '/admin/users/list') {
                        queries.add(body['query'] ?? '');
                        return {
                          'items': body['query'] == 'Flores'
                              ? [
                                  {
                                    'uid': 'isolated',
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
          expect(find.byKey(const Key('admin-global-user-search')), findsOneWidget);
          expect(find.byType(DropdownMenu<String>), findsNWidgets(3));
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
