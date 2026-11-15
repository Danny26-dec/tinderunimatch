// Widget-only fixtures; no Firebase/Cloudinary requests and no real reports.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/reports_pages.dart';
import 'package:tinderunimatch/backend.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'HU-42 formulario valida Otros y confirma solo tras respuesta: $dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(700, 1100));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        Map<String, dynamic>? sent;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showReportDialog(
                    context,
                    targetUid: 'fixture-target',
                    targetName: 'Fixture local',
                    reasons: Stream.value([
                      {
                        'id': 'fixture-other',
                        'label': 'Otros',
                        'enabled': true,
                      },
                    ]),
                    request: (path, body) async {
                      sent = body;
                      return {'id': 'fixture-only', 'status': 'pending'};
                    },
                  ),
                  child: const Text('Abrir denuncia'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir denuncia'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Enviar denuncia'));
        await tester.pumpAndSettle();
        expect(sent, isNull);
        expect(find.textContaining('Selecciona un motivo'), findsOneWidget);
        await tester.tap(find.text('Seleccionar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Otros').last);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Otros');
        await tester.tap(find.text('Enviar denuncia'));
        await tester.pumpAndSettle();
        expect(sent, isNull);
        await tester.enterText(
          find.byType(TextField).first,
          'Comportamiento inapropiado',
        );
        await tester.tap(find.text('Enviar denuncia'));
        await tester.pumpAndSettle();
        expect(sent?['customReason'], 'Comportamiento inapropiado');
        expect(sent?['targetUid'], 'fixture-target');
        expect(
          find.text('Denuncia enviada. El equipo la revisará.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'HU-65/66 panel compacto filtra y exige decisión antes de resolver: $dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(700, 1100));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        bool resolved = false;
        int reviews = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ReportsPanel(
                  request: (path, body) async {
                    if (path == '/reports/review') {
                      reviews++;
                      resolved = true;
                      return {'ok': true};
                    }
                    return {
                      'items': resolved
                          ? []
                          : [
                              {
                                'id': 'fixture-id',
                                'reason': 'Motivo fixture',
                                'targetName': 'Cuenta fixture',
                                'reporterName': 'Emulador',
                                'status': 'pending',
                                'hasEvidence': false,
                                'createdAt': {'_seconds': 0},
                              },
                            ],
                      'cursor': null,
                    };
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Motivo fixture').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Resolver'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();
        expect(reviews, 0);
        expect(
          find.text('Escribe una decisión antes de continuar.'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byType(TextField),
          'Se archiva en esta prueba aislada',
        );
        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();
        expect(reviews, 1);
        expect(find.text('No hay denuncias pendientes.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'fallo de consulta no se presenta como lista vacía real: $dark',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ReportsPanel(
                  request: (p, b) async =>
                      throw const ApiException('Sin conexión de prueba'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sin conexión de prueba'), findsOneWidget);
        expect(find.text('No hay denuncias pendientes.'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
