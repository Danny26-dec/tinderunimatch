import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/discovery_filters_hint.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'filtros propios explican signo y votos sin cambiar datos, tema=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var edit = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: DiscoveryFiltersHint(
                filters: const {
                  'minAge': 18,
                  'maxAge': 30,
                  'zodiacSigns': ['Aries'],
                  'careers': ['Medicina'],
                },
                onEdit: () => edit++,
              ),
            ),
          ),
        );
        expect(find.text('Signos: Aries'), findsOneWidget);
        expect(
          find.textContaining('Los perfiles ya votados no se repiten'),
          findsOneWidget,
        );
        await tester.tap(find.text('Revisar mis filtros'));
        expect(edit, 1);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'cabecera compacta con nombre y fotografía del contacto, tema=$dark',
      (tester) async {
        var openedProfile = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              appBar: AppBar(
                leading: const BackButton(),
                title: ChatContactTitle(
                  name: 'Contacto aislado',
                  portrait: const Icon(Icons.person),
                  onPortraitTap: () => openedProfile = true,
                ),
                actions: [
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'block', child: Text('Bloquear')),
                      PopupMenuItem(value: 'report', child: Text('Denunciar')),
                      PopupMenuItem(
                        value: 'unmatch',
                        child: Text('Finalizar conexión'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        expect(find.text('Contacto aislado'), findsOneWidget);
        expect(find.byType(BackButton), findsOneWidget);
        await tester.tap(find.byIcon(Icons.person));
        expect(openedProfile, isTrue);
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        for (final label in ['Bloquear', 'Denunciar', 'Finalizar conexión']) {
          expect(find.text(label), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
