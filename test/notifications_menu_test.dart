import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/notifications_menu.dart';
import 'package:tinderunimatch/settings_pages.dart';

// Presentation fixtures only; no Firebase writes or real notifications are created.
NotificationItem item(int id, {bool unread = true}) => NotificationItem(
  id: 'local-$id',
  title: 'Aviso $id',
  message: 'Mensaje $id',
  unread: unread,
  date: DateTime.utc(2026, 11, 15, 12, 30).add(Duration(minutes: id)),
  type: 'verification',
);

class RouteCounter extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

Widget host(
  ValueNotifier<List<NotificationItem>> source, {
  bool dark = true,
  RouteCounter? observer,
  Future<void> Function(NotificationItem)? markRead,
}) => MaterialApp(
  theme: matchTheme(dark),
  navigatorObservers: [?observer],
  home: Scaffold(
    appBar: AppBar(
      title: const Text('MatchU'),
      actions: [
        ValueListenableBuilder<List<NotificationItem>>(
          valueListenable: source,
          builder: (context, items, _) => NotificationsMenu(
            items: items,
            onRead:
                markRead ??
                (n) async {
                  source.value = [
                    for (final p in source.value)
                      if (p.id == n.id)
                        NotificationItem(
                          id: p.id,
                          title: p.title,
                          message: p.message,
                          date: p.date,
                          unread: false,
                          type: p.type,
                        )
                      else
                        p,
                  ];
                },
          ),
        ),
        IconButton(
          tooltip: 'Configuración',
          onPressed: () {},
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    ),
    body: const Center(
      child: Text('Contenido principal', key: ValueKey('outside-menu')),
    ),
  ),
);
void main() {
  testWidgets(
    'Punto desaparece al leer todas y reaparece con una nueva sin cerrar el panel',
    (tester) async {
      final source = ValueNotifier([item(1)]);
      addTearDown(source.dispose);
      await tester.pumpWidget(host(source));
      expect(
        find.byKey(const ValueKey('notifications-unread-dot')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Notificaciones'));
      await tester.pumpAndSettle();
      expect(find.text('Mensaje 1'), findsOneWidget);
      await tester.tap(find.text('Mensaje 1'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('notifications-unread-dot')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('notifications-panel')), findsOneWidget);
      source.value = [...source.value, item(2)];
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('notifications-unread-dot')),
        findsOneWidget,
      );
      expect(find.text('Mensaje 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final dark in [true, false]) {
    testWidgets(
      'Panel compacto a la derecha, debajo del icono, sin navegación: $dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final source = ValueNotifier([item(0)]);
        addTearDown(source.dispose);
        final routes = RouteCounter();
        await tester.pumpWidget(host(source, dark: dark, observer: routes));
        final before = routes.pushes,
            bell = tester.getRect(find.byTooltip('Notificaciones'));
        await tester.tap(find.byTooltip('Notificaciones'));
        await tester.pumpAndSettle();
        final panel = tester.getRect(
          find.byKey(const ValueKey('notifications-panel')),
        );
        expect(panel.width, lessThanOrEqualTo(360));
        expect(panel.height, lessThanOrEqualTo(420));
        expect(panel.top, greaterThanOrEqualTo(bell.bottom));
        expect(panel.right, closeTo(bell.right, 2));
        expect(routes.pushes, before);
        expect(find.text('15/11/2026 · 08:30'), findsOneWidget);
        await tester.tap(find.byTooltip('Cerrar notificaciones'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('notifications-panel')), findsNothing);
        await tester.tap(find.byTooltip('Notificaciones'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('outside-menu')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('notifications-panel')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets('Nombre e icono de tema conservando las paletas: $dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: const Scaffold(body: ThemeMenuLabel()),
        ),
      );
      expect(find.text(dark ? 'Modo claro' : 'Modo oscuro'), findsOneWidget);
      expect(
        find.byIcon(
          dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        ),
        findsOneWidget,
      );
    });
    testWidgets('Cerrar sesión conserva su opción y contraste, oscuro=$dark', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? selection;
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: Scaffold(
            appBar: AppBar(
              actions: [
                PopupMenuButton<String>(
                  tooltip: 'Ajustes',
                  onSelected: (value) => selection = value,
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'theme', child: ThemeMenuLabel()),
                    PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'logout',
                      child: SessionExitMenuLabel(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      final option = find.byType(SessionExitMenuLabel);
      expect(option, findsOneWidget);
      final label = find.text('Cerrar sesión');
      final text = tester.widget<RichText>(
        find.descendant(of: label, matching: find.byType(RichText)),
      );
      expect(text.text.style?.color, MatchColors.onSelected);
      final fill = tester.widget<Container>(
        find.descendant(of: option, matching: find.byType(Container)).first,
      );
      expect(
        (fill.decoration as BoxDecoration).color,
        MatchColors.sessionExit(dark),
      );
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(selection, 'logout');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'Móvil: lista con desplazamiento interno y panel dentro de la pantalla',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final source = ValueNotifier(
        List.generate(30, (n) => item(n, unread: n.isEven)),
      );
      addTearDown(source.dispose);
      await tester.pumpWidget(host(source));
      await tester.tap(find.byTooltip('Notificaciones'));
      await tester.pumpAndSettle();
      final panel = tester.getRect(
        find.byKey(const ValueKey('notifications-panel')),
      );
      expect(panel.left, greaterThanOrEqualTo(0));
      expect(panel.right, lessThanOrEqualTo(360));
      expect(panel.height, lessThanOrEqualTo(420));
      await tester.scrollUntilVisible(
        find.text('Mensaje 0'),
        300,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('notifications-list')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Mensaje 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Error de lectura conserva el punto y ofrece mensaje sin fingir leído',
    (tester) async {
      final source = ValueNotifier([item(1)]);
      addTearDown(source.dispose);
      await tester.pumpWidget(
        host(
          source,
          markRead: (_) async {
            throw Exception('Fixture local');
          },
        ),
      );
      await tester.tap(find.byTooltip('Notificaciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mensaje 1'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('notifications-unread-dot')),
        findsOneWidget,
      );
      expect(
        find.text('No se pudo marcar como leída. Inténtalo de nuevo.'),
        findsOneWidget,
      );
    },
  );
}
