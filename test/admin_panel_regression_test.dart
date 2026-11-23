import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_moderation_pages.dart';
import 'package:tinderunimatch/admin_stage2_widgets.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final dark in [false, true]) {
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
