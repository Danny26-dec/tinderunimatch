import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_moderation_pages.dart';
import 'package:tinderunimatch/admin_panel.dart';
import 'package:tinderunimatch/admin_stage2_widgets.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  testWidgets('Los filtros administrativos dejan de apretarse en móvil', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminFilters(
            catalog: const {},
            values: const {},
            change: (_, _) {},
            department: true,
            academic: true,
            studentStatus: true,
          ),
        ),
      ),
    );
    final selects = tester.widgetList<AdminSelect>(find.byType(AdminSelect));
    expect(selects, hasLength(4));
    expect(selects.map((select) => select.width), everyElement(320));
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    for (final width in [320.0, 960.0]) {
      testWidgets(
        'Las filas conservan detalle, estado y acciones ($dark, $width)',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 660));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          var opened = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark, administration: true),
              home: Scaffold(
                body: AdminRecordList([
                  (
                    title: 'Solicitud de revisión universitaria',
                    detail: 'Registro académico · Carrera y universidad verificadas',
                    status: 'in_review',
                    actions: [
                      IconButton(
                        onPressed: () => opened = true,
                        tooltip: 'Ver detalle',
                        icon: const Icon(Icons.visibility_outlined, size: 19),
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          );
          expect(
            find.text('Solicitud de revisión universitaria'),
            findsOneWidget,
          );
          expect(find.text('En revisión'), findsOneWidget);
          expect(
            find.text('Acciones'),
            width >= 620 ? findsOneWidget : findsNothing,
          );
          await tester.tap(find.byTooltip('Ver detalle'));
          expect(opened, isTrue);
          if (width < 620) {
            expect(
              tester.getTopLeft(find.byTooltip('Ver detalle')).dy,
              greaterThan(
                tester
                    .getBottomLeft(
                      find.text(
                        'Registro académico · Carrera y universidad verificadas',
                      ),
                    )
                    .dy,
              ),
            );
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
    for (final width in [320.0, 380.0, 768.0, 1260.0]) {
      testWidgets('Los módulos administrativos se renderizan ($dark, $width)', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: AdminPanel(
                fullAdministration: true,
                adminName: 'Cuenta de prueba',
                request: (path, input) async => switch (path.split('/').last) {
                  'dashboard' => {
                    'counts': {'students': 10},
                    'charts': {
                      'likeRanking': [
                        {'label': 'Estudiante A', 'count': 8, 'percent': 80},
                        {'label': 'Estudiante B', 'count': 2, 'percent': 20},
                      ],
                      'registrationTimeline': [
                        {'label': '2026-01', 'count': 2},
                        {'label': '2026-02', 'count': 4},
                        {'label': '2026-03', 'count': 1},
                      ],
                    },
                  },
                  'catalog' => {
                    'universities': [
                      {
                        'id': 'u',
                        'label': 'Universidad de prueba',
                        'acronym': 'UP',
                        'locations': {
                          'lp': ['La Paz'],
                        },
                      },
                    ],
                    'departments': [
                      {'id': 'lp', 'label': 'La Paz'},
                    ],
                  },
                  _ => {'items': [], 'total': 0},
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Administrador'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Resumen general')).dy,
          lessThan(tester.getTopLeft(find.text('Rankings')).dy),
        );
        final analysis = find.ancestor(
          of: find.text('Estudiantes y oferta académica'),
          matching: find.byType(AdminSurface),
        );
        expect(analysis, findsOneWidget);
        expect(
          find.descendant(
            of: analysis,
            matching: find.byKey(const ValueKey('admin-evolution-area')),
          ),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.text('Evolución en el tiempo')).dy,
          greaterThan(tester.getTopLeft(find.text('Rankings')).dy),
        );
        expect(
          find.descendant(
            of: analysis,
            matching: find.text('Registros y actividad'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: analysis,
            matching: find.text('Interacciones y conversaciones'),
          ),
          findsOneWidget,
        );
        final bars = tester
            .widgetList<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .toList();
        expect(bars.map((bar) => bar.value), [0.8, 0.2]);
        expect(bars.every((bar) => bar.color != bar.backgroundColor), isTrue);
        expect(tester.takeException(), isNull, reason: 'Dashboard inicial');
        for (final (index, module) in adminModules.indexed.skip(1)) {
          if (width >= 805) {
            await tester.tap(find.widgetWithText(ListTile, module));
          } else {
            final dropdown = tester.widget<PopupMenuButton<int>>(
              find.byType(PopupMenuButton<int>),
            );
            dropdown.onSelected!(index);
          }
          await tester.pumpAndSettle();
          final label = switch (index) {
            1 || 4 => 'Sin coincidencias.',
            2 => 'Universidad de prueba',
            3 => 'Sin solicitudes pendientes',
            5 => 'Sin denuncias en este período',
            7 => 'Administradores activos',
            _ => 'Tipo de reporte',
          };
          expect(find.text(label), findsOneWidget);
          if (index == 6) {
            if (width < 520) {
              expect(
                tester.getTopLeft(find.text('Universidad')).dy,
                greaterThan(tester.getTopLeft(find.text('Departamento')).dy),
              );
            }
            for (final action in [
              'Limpiar',
              'Buscar',
              'Vista previa',
              'Exportar PDF',
            ]) {
              expect(find.text(action), findsOneWidget);
            }
            expect(
              tester
                  .widget<OutlinedButton>(
                    find.ancestor(
                      of: find.text('Vista previa'),
                      matching: find.byWidgetPredicate(
                        (widget) => widget is OutlinedButton,
                      ),
                    ),
                  )
                  .onPressed,
              isNull,
            );
          }
          expect(
            tester.takeException(),
            isNull,
            reason: 'Desbordamiento al abrir $module a $width px.',
          );
        }
      });
    }
    for (final width in [380.0, 760.0, 1260.0]) {
      testWidgets('Verificaciones renderiza sus estados ($dark, $width)', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdminModerationPage(
                  verifications: true,
                  request: (path, input) async {
                    expect(path, '/verifications/list');
                    return {
                      'items': [
                        if (input['status'] == 'pending')
                          {
                            'id': 'verification-test',
                            'status': 'pending',
                            'createdAt': '2026-05-04T15:00:00Z',
                            'student': {'displayName': 'Estudiante de prueba'},
                          },
                      ],
                    };
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Estudiante de prueba'), findsOneWidget);
        await tester.tap(find.text('Aprobadas'));
        await tester.pumpAndSettle();
        expect(find.text('Sin solicitudes aprobadas'), findsOneWidget);
        await tester.tap(find.text('Rechazadas'));
        await tester.pumpAndSettle();
        expect(find.text('Sin solicitudes rechazadas'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Denuncias consulta desde el primer día del mes hasta hoy', (
    tester,
  ) async {
    final today = adminToday();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminModerationPage(
            verifications: false,
            request: (path, input) async {
              expect(path, '/reports/moderation-list');
              expect(
                input['from'],
                adminDateInput(DateTime(today.year, today.month)),
              );
              expect(input['to'], adminDateInput(today));
              return {'items': [], 'reasons': []};
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sin denuncias en este período'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
