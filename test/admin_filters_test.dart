import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/administration_pages.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'Filtros administrativos visibles y conteo global recibido, tema=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        Map<String, dynamic>? last;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdministrationUsers(
                  request: (path, b) async {
                    last = b;
                    return {
                      'items': [],
                      'matchedCount': b['city'] == 'La Paz' ? 5 : 30,
                      'availableFilters': {
                        'universities': ['Universidad A'],
                        'cities': ['La Paz'],
                      },
                    };
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Usuarios coincidentes: 30'), findsOneWidget);
        expect(find.text('Universidad'), findsWidgets);
        expect(find.text('Ciudad'), findsWidgets);
        expect(find.text('Signo zodiacal'), findsWidgets);
        final cityArrow = find.byIcon(Icons.arrow_drop_down).hitTestable().at(1);
        await tester.ensureVisible(cityArrow);
        await tester.tap(cityArrow);
        await tester.pumpAndSettle();
        await tester.tap(find.text('La Paz').hitTestable().last);
        await tester.pumpAndSettle();
        expect(last?['city'], 'La Paz');
        expect(find.text('Usuarios coincidentes: 5'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
