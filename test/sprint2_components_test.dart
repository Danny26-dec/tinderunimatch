import 'package:tinderunimatch/profile_preview.dart';

import 'profile_media_ui_test.dart' as fixtures;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/sprint2_components.dart';
import 'package:tinderunimatch/administration_pages.dart';
import 'package:tinderunimatch/social_settings_pages.dart';

// Isolated request fixtures. These are never production counters, matches or reports.
void main() {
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
      await tester.tap(find.text('Enviar mensaje'));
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
