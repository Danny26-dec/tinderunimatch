import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/media_uploader.dart';
import 'package:tinderunimatch/profile_preview.dart';

// Image bytes are ONLY a local widget fixture, never uploaded or real-media evidence.
final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
);
void main() {
  for (final dark in [true, false]) {
    testWidgets(
      'Álbum identifica principal y portada y mantiene acciones independientes: $dark',
      (tester) async {
        String? selected, changed, removed;
        final photos = [
          {'id': 'local-fixture', 'main': true, 'cover': true, 'bytes': null},
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: PersonalPhotos(
                  photos: photos,
                  busy: false,
                  onSelect: (p, f) => selected = f,
                  onReplace: (p) => changed = p['id'],
                  onRemove: (p) => removed = p['id'],
                ),
              ),
            ),
          ),
        );
        expect(find.text('Principal'), findsOneWidget);
        expect(find.text('Portada'), findsOneWidget);
        await tester.tap(find.text('Foto de portada'));
        expect(selected, 'coverPhotoId');
        await tester.tap(find.byTooltip('Cambiar fotografía'));
        expect(changed, 'local-fixture');
        await tester.tap(find.byTooltip('Quitar fotografía'));
        expect(removed, 'local-fixture');
        expect(tester.takeException(), isNull);
      },
    );
    for (final width in [360.0, 1100.0]) {
      testWidgets(
        'Vista pública sin datos privados, tema $dark, ancho $width',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: const PublicProfileCard(
                        profile: {
                          'firstName': 'Perfil de prueba local',
                          'age': 25,
                          'career': 'Arte y Diseño',
                          'city': 'La Paz',
                          'semester': 3,
                          'bio': 'Fixture visual, sin datos reales',
                          'email': 'private@example.test',
                          'dob': '2000-01-01',
                          'card': 'PRIVATE_CARD',
                          'lastName': 'PRIVATE_LAST_NAME',
                        },
                        photos: [],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(find.text('Arte y Diseño'), findsOneWidget);
          expect(find.textContaining('private@example.test'), findsNothing);
          expect(find.textContaining('2000-01-01'), findsNothing);
          expect(find.textContaining('PRIVATE_CARD'), findsNothing);
          expect(find.textContaining('PRIVATE_LAST_NAME'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'Carnet muestra vista previa y elegir otra no confirma el envío',
    (tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) =>
                        SelectedImagePreview(bytes: pixel, isCard: true),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Confirmar envío privado'), findsOneWidget);
      expect(result, isNull);
      await tester.tap(find.text('Elegir otra imagen'));
      await tester.pumpAndSettle();
      expect(result, false);
    },
  );
}
