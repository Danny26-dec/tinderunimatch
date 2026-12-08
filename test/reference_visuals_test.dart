import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/match_visuals.dart';
import 'package:tinderunimatch/social_unread.dart';
import 'package:tinderunimatch/student_home.dart';

void main() {
  for (final dark in [true, false]) {
    for (final width in [320.0, 768.0, 1000.0]) {
      testWidgets(
        'La barra tiene cinco pestañas y avisa en Match y Chats ($dark, $width)',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          var selected = StudentTab.home;
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: StatefulBuilder(
                builder: (context, setState) => Scaffold(
                  bottomNavigationBar: StudentNavigationBar(
                    selected: selected,
                    matchUnread: true,
                    chatsUnread: true,
                    onSelected: (tab) => setState(() => selected = tab),
                  ),
                ),
              ),
            ),
          );
          const labels = ['Inicio', 'Descubrir', 'Match', 'Chats', 'Perfil'];
          final bar = find.byType(NavigationBar);
          expect(tester.widget<NavigationBar>(bar).selectedIndex, 0);
          expect(
            tester
                .widgetList<NavigationDestination>(
                  find.byType(NavigationDestination),
                )
                .map((destination) => destination.label),
            labels,
          );
          expect(find.byType(SocialUnreadDot), findsNWidgets(2));
          for (final (index, label) in labels.indexed) {
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
            expect(selected, StudentTab.values[index]);
            expect(tester.widget<NavigationBar>(bar).selectedIndex, index);
          }
          expect(tester.takeException(), isNull);
        },
      );
      testWidgets(
        'Inicio saluda por nombre y conecta sus dos acciones ($dark, $width)',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 820));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          var discover = false;
          var editProfile = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: StudentWelcome(
                    firstName: 'Ana',
                    onDiscover: () => discover = true,
                    onEditProfile: () => editProfile = true,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('¡Hola, Ana!'), findsOneWidget);
          expect(find.text('¡Bienvenida a MatchU!'), findsOneWidget);
          expect(find.byIcon(Icons.favorite_rounded), findsNothing);
          await tester.ensureVisible(
            find.byKey(const ValueKey('home-discover')),
          );
          await tester.tap(find.byKey(const ValueKey('home-discover')));
          expect(discover, isTrue);
          await tester.ensureVisible(
            find.byKey(const ValueKey('home-edit-profile')),
          );
          await tester.tap(find.byKey(const ValueKey('home-edit-profile')));
          expect(editProfile, isTrue);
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
            width >= 920 ? findsOneWidget : findsNothing,
          );
          expect(find.byType(MatchWordmark), findsWidgets);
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
      expect(find.text('Administrador'), findsOneWidget);
      await tester.tap(find.text('Administrador'));
      await tester.pumpAndSettle();
      expect(selected, 'admin');
      expect(tester.takeException(), isNull);
    },
  );
}
