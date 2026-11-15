import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/match_visuals.dart';

void main() {
  for (final dark in [true, false]) {
    for (final width in [320.0, 1000.0]) {
      testWidgets(
        'Referencia: inicio universitario adaptable tema $dark ancho $width',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          bool discover = false, edit = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: MatchHomeWelcome(
                        firstName: 'Estudiante',
                        onDiscover: () => discover = true,
                        onEdit: () => edit = true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(
            find.text('Personas reales.\nConexiones que cuentan.'),
            findsOneWidget,
          );
          expect(find.byType(CampusCards), findsOneWidget);
          await tester.ensureVisible(find.text('Descubrir personas'));
          await tester.tap(find.text('Descubrir personas'));
          expect(discover, true);
          await tester.ensureVisible(find.text('Editar mi perfil'));
          await tester.tap(find.text('Editar mi perfil'));
          expect(edit, true);
          expect(tester.takeException(), isNull);
        },
      );
      testWidgets(
        'Referencia: acceso legible y sin desbordamientos tema $dark ancho $width',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          bool submitted = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: MatchAuthShell(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Inicia sesión'),
                      const TextField(
                        decoration: InputDecoration(
                          labelText: 'Correo electrónico',
                        ),
                      ),
                      const TextField(
                        obscureText: true,
                        decoration: InputDecoration(labelText: 'Contraseña'),
                      ),
                      GradientAction(
                        text: 'Iniciar sesión',
                        onPressed: () => submitted = true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          expect(
            find.text('Conecta con alguien\nque te entienda.'),
            findsOneWidget,
          );
          expect(find.text('MatchU'), findsOneWidget);
          await tester.ensureVisible(find.text('Iniciar sesión'));
          await tester.tap(find.text('Iniciar sesión'));
          expect(submitted, true);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'Selector compacto: flecha junto al texto, selección y permisos conservados',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CompactDropdown<String>(
                  initialValue: 'student',
                  decoration: const InputDecoration(
                    labelText: 'Vista de la cuenta',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'student',
                      child: Text('Estudiante'),
                    ),
                    DropdownMenuItem(
                      value: 'admin',
                      child: Text('Administrador'),
                    ),
                    DropdownMenuItem(
                      value: 'super',
                      enabled: false,
                      child: Text('Superadministrador'),
                    ),
                  ],
                  onChanged: (value) => selected = value,
                ),
              ],
            ),
          ),
        ),
      );
      final label = tester.getRect(find.text('Estudiante')),
          arrow = tester.getRect(find.byIcon(Icons.expand_more));
      expect(arrow.left - label.right, lessThanOrEqualTo(12));
      expect(
        tester.getSize(find.byType(PopupMenuButton<String>)).width,
        lessThan(240),
      );
      await tester.tap(find.byTooltip('Vista de la cuenta'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PopupMenuItem<String>>(
              find.ancestor(
                of: find.text('Superadministrador'),
                matching: find.byType(PopupMenuItem<String>),
              ),
            )
            .enabled,
        false,
      );
      await tester.tap(find.text('Administrador'));
      await tester.pumpAndSettle();
      expect(selected, 'admin');
      expect(tester.takeException(), isNull);
    },
  );
}
