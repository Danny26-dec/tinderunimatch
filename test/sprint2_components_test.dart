import 'package:tinderunimatch/profile_preview.dart';

import 'profile_media_ui_test.dart' as fixtures;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/sprint2_components.dart';
import 'package:tinderunimatch/administration_pages.dart';
import 'package:tinderunimatch/social_settings_pages.dart';
import 'package:tinderunimatch/match_experience.dart';
import 'package:tinderunimatch/match_visuals.dart';
import 'package:tinderunimatch/admin_stage2_widgets.dart';
import 'package:tinderunimatch/admin_data_pages.dart';

// Isolated request fixtures. These are never production counters, matches or reports.
void main() {
  test(
    'Los filtros administrativos respetan el inicio real y el día de Bolivia',
    () {
      expect(adminDateDisplay('2026-11-14'), '14/11/2026');
      expect(
        adminPeriodError('2026-11-13', ''),
        'La fecha es anterior al inicio de los registros.',
      );
      expect(
        adminPeriodError('2026-02-30', ''),
        'Selecciona una fecha válida.',
      );
      final tomorrow = adminDateInput(
        adminToday().add(const Duration(days: 1)),
      );
      expect(
        adminPeriodError(tomorrow, ''),
        'No puedes seleccionar una fecha futura.',
      );
      expect(
        adminPeriodError('2026-11-22', '2026-11-21'),
        'La fecha Desde no puede ser posterior a la fecha Hasta.',
      );
      expect(adminPeriodError('2026-11-22', '2026-11-22'), isNull);
    },
  );
  for (final dark in [false, true]) {
    for (final width in [320.0, 768.0, 1280.0]) {
      testWidgets(
        'Radar de búsqueda y grupos de opciones se adaptan ($dark, $width)',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: width,
                    child: const SearchingStudentsRadar(),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          final hearts = find.byIcon(Icons.favorite_rounded);
          expect(hearts, findsNWidgets(5));
          final before = tester.getTopLeft(hearts.first);
          await tester.pump(const Duration(milliseconds: 900));
          expect(tester.getTopLeft(hearts.first), isNot(before));
          expect(
            find.text('Buscando estudiantes compatibles...'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: MatchOptionWrap(
                  children: [
                    for (var i = 0; i < 12; i++)
                      FilterChip(
                        label: Text('Opción ${i + 1}'),
                        selected: i.isEven,
                        onSelected: (_) {},
                      ),
                  ],
                ),
              ),
            ),
          );
          final wrap = tester.widget<Wrap>(find.byType(Wrap));
          expect(wrap.spacing, 8);
          expect(wrap.runSpacing, 8);
          expect(find.byType(FilterChip), findsNWidgets(12));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  for (final dark in [false, true]) {
    for (final width in [360.0, 1280.0]) {
      testWidgets(
        'Vista previa de reportes navega y se adapta ($dark, $width)',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          var generated = false;
          Future<Map<String, dynamic>> request(
            String path,
            Map<String, dynamic> body,
          ) async {
            if (path.endsWith('/preview')) {
              generated = true;
              return {
                'title': 'Informe general de MatchU',
                'actor': 'Administradora de prueba',
                'date': '2026-12-02T14:30:00Z',
                'period': {'from': null, 'to': null},
                'filters': <String>[],
                'counts': {'students': 2},
                'overview': null,
                'charts': {
                  'students': [
                    {'label': 'Activa', 'count': 2, 'percent': 100.0},
                  ],
                  'matches': [
                    {'label': 'Confirmado', 'count': 1, 'percent': 100.0},
                  ],
                  'gender': [
                    {'label': 'Mujer', 'count': 1, 'percent': 100.0},
                  ],
                  'verifications': [
                    {'label': 'Aprobada', 'count': 1, 'percent': 100.0},
                  ],
                },
                'sections': <String, dynamic>{},
                'items': <Map<String, dynamic>>[],
                'snapshotId': 'snapshot-fixture',
              };
            }
            throw StateError('Solicitud inesperada');
          }

          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: AdminReportsPage(request: request, catalog: const {}),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Buscar'));
          await tester.pumpAndSettle();
          expect(generated, isTrue);
          expect(find.text('Vista previa del informe'), findsNothing);
          await tester.tap(find.text('Vista previa'));
          await tester.pumpAndSettle();
          expect(find.textContaining('Sección 1 de 4'), findsOneWidget);
          expect(
            find.textContaining('Usuarios y universidades'),
            findsOneWidget,
          );
          await tester.tap(find.byTooltip('Sección siguiente'));
          await tester.pumpAndSettle();
          expect(find.textContaining('Sección 2 de 4'), findsOneWidget);
          await tester.tap(find.byTooltip('Cerrar vista previa'));
          await tester.pumpAndSettle();
          expect(find.text('Vista previa del informe'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final dark in [false, true]) {
    testWidgets('Tus matches usa foto circular y avatar alternativo ($dark)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: const Scaffold(
            body: SizedBox.square(
              dimension: 48,
              child: ClipOval(
                child: MatchPortrait(matchId: 'fixture-match', side: 'other'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final dark in [false, true]) {
    testWidgets(
      'Radar adaptable muestra solo perfiles recibidos y selecciona/busca, oscuro=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 750));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        int? selected;
        int searches = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: MatchRadar(
                items: const [
                  {'firstName': 'Fixture A'},
                  {'firstName': 'Fixture B'},
                ],
                busy: false,
                onSelect: (i) => selected = i,
                onSearch: () => searches++,
              ),
            ),
          ),
        );
        expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
        await tester.tap(find.byTooltip('Ver Fixture B'));
        expect(selected, 1);
        await tester.tap(find.text('Buscar nuevamente'));
        expect(searches, 1);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets('Match animado ofrece chat o continuar, oscuro=$dark', (
      tester,
    ) async {
      int chat = 0, continued = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: Scaffold(
            body: MatchCelebration(
              selfPortrait: const Icon(Icons.face, key: Key('foto-propia')),
              otherPortrait: const Icon(Icons.face, key: Key('foto-del-match')),
              onChat: () => chat++,
              onContinue: () => continued++,
            ),
          ),
        ),
      );
      expect(find.text('¡Es un Match!'), findsOneWidget);
      expect(find.text('Ambos quieren conocerse'), findsOneWidget);
      expect(find.byKey(const Key('foto-propia')), findsOneWidget);
      expect(find.byKey(const Key('foto-del-match')), findsOneWidget);
      final initial = tester.getTopLeft(
        find.byIcon(Icons.favorite_rounded).first,
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.getTopLeft(find.byIcon(Icons.favorite_rounded).first).dy,
        lessThan(initial.dy),
      );
      await tester.tap(find.text('Iniciar conversación'));
      expect(chat, 1);
      await tester.tap(find.text('Seguir descubriendo'));
      expect(continued, 1);
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'Panel distingue fallo de ceros y actualiza valores recibidos, oscuro=$dark',
      (tester) async {
        int calls = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdministrationDashboard(
                  request: (path, body) async {
                    calls++;
                    return {
                      'counts': {
                        'users': 17,
                        'visibleProfiles': 8,
                        'matches': 3,
                        'activeMatches': 2,
                        'pendingVerifications': 1,
                        'pendingReports': 0,
                        'suspended': 0,
                        'blocked': 1,
                      },
                      'activity': [],
                      'updatedAt': '2026-11-15T16:00:00Z',
                      'source': 'Fixture local',
                    };
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('17'), findsOneWidget);
        await tester.tap(find.text('Actualizar'));
        await tester.pumpAndSettle();
        expect(calls, 2);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'Error del panel se muestra sin inventar contadores, oscuro=$dark',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: AdministrationDashboard(
                request: (_, _) async => throw Exception('Fallo controlado'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Fallo controlado'), findsOneWidget);
        expect(find.text('0'), findsNothing);
      },
    );
    testWidgets(
      'Preferencias de avisos guardan selección propia, oscuro=$dark',
      (tester) async {
        Map<String, dynamic>? saved;
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: NotificationPreferencesPage(
              request: (path, body) async {
                if (path.endsWith('/get')) {
                  return {
                    'preferences': {
                      'match': true,
                      'message': true,
                      'superlike': true,
                      'compatibility': false,
                    },
                  };
                }
                saved = body;
                return {'ok': true};
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mensajes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar preferencias'));
        await tester.pumpAndSettle();
        expect(saved?['message'], false);
        expect(saved?['match'], true);
      },
    );
  }

  for (final dark in [false, true]) {
    testWidgets('Compatibilidad pública sin fechas privadas, oscuro=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PublicProfileCard(
                profile: const {
                  'firstName': 'Fixture',
                  'age': 25,
                  'career': 'Arte',
                  'dob': 'PRIVATE_DOB',
                  'email': 'PRIVATE_EMAIL',
                  'compatibility': {
                    'sharedInterests': ['Cine'],
                    'sharedHobbies': ['Lectura'],
                    'sharedIntentions': ['Amistad'],
                    'careerMatch': true,
                  },
                  'distanceKmApprox': 10,
                },
                photos: const [],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Interés en común · Cine'), findsOneWidget);
      expect(find.text('Pasatiempo en común · Lectura'), findsOneWidget);
      expect(find.text('Ambos buscan · Amistad'), findsOneWidget);
      expect(find.text('Aprox. 10 km'), findsOneWidget);
      expect(find.textContaining('PRIVATE_'), findsNothing);
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'Fotos de moderación delegadas al API autorizado sin repetir cargas, oscuro=$dark',
      (tester) async {
        var calls = 0;
        final user = {
          'uid': 'fixture',
          'name': 'Fixture',
          'age': 25,
          'career': 'Arte',
          'photoIds': ['main', 'cover'],
          'mainPhotoId': 'main',
          'coverPhotoId': 'cover',
        };
        Widget page() => MaterialApp(
          theme: matchTheme(dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: AdministrationProfilePhotos(
                user: user,
                image: (path, body) async {
                  expect(path, '/admin/users/photo');
                  expect(body['uid'], 'fixture');
                  calls++;
                  return fixtures.pixel;
                },
              ),
            ),
          ),
        );
        await tester.pumpWidget(page());
        await tester.pumpAndSettle();
        expect(calls, 2);
        expect(find.byType(ClipOval), findsOneWidget);
        await tester.pumpWidget(page());
        await tester.pumpAndSettle();
        expect(calls, 2);
        expect(tester.takeException(), isNull);
      },
    );
  }
  test('Separadores de fechas y zona administrativa', () {
    final today = DateTime(2026, 11, 15, 18);
    expect(chatDayLabel(today, today), 'Hoy');
    expect(chatDayLabel(DateTime(2026, 11, 14), today), 'Ayer');
    expect(chatDayLabel(DateTime(2026, 10, 1), today), '01/10/2026');
    expect(administrationDate('2026-11-15T16:00:00Z'), '15/11/2026 · 12:00');
  });
  testWidgets('Insertar emoji selecciona sin enviar mensaje', (tester) async {
    String? value;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => value = await pickChatEmoji(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('😊'));
    await tester.pumpAndSettle();
    expect(value, '😊');
  });
  testWidgets(
    'Sanción: un reintento conserva el ID y no confirma antes de respuesta',
    (tester) async {
      final requests = <String>[];
      final user = {
        'uid': 'fixture-student',
        'name': 'Fixture estudiante',
        'email': 'fixture@example.test',
        'status': 'active',
        'age': 25,
        'career': 'Arte',
        'semester': 3,
        'city': 'La Paz',
        'bio': 'Solo fixture',
        'verificationStatus': 'approved',
        'moderationStatus': 'allowed',
        'photoIds': <String>[],
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AdministrationUsers(
                request: (path, body) async {
                  if (path.endsWith('/list')) {
                    return {
                      'items': [user],
                      'cursor': null,
                    };
                  }
                  if (path.endsWith('/detail')) return {'user': user};
                  requests.add(body['requestId']);
                  if (requests.length == 1) {
                    throw Exception('Fallo de red controlado');
                  }
                  return {'ok': true};
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fixture estudiante'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'Motivo de prueba aislada',
      );
      await tester.ensureVisible(find.text('Suspender'));
      await tester.tap(find.text('Suspender'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Fallo de red controlado'), findsOneWidget);
      await tester.tap(find.text('Suspender'));
      await tester.pumpAndSettle();
      expect(requests.length, 2);
      expect(requests[0], requests[1]);
      expect(tester.takeException(), isNull);
    },
  );
}
