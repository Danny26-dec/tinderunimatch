import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/match_visuals.dart';
import 'package:tinderunimatch/profile_preview.dart';
import 'package:tinderunimatch/media_uploader.dart';

// Local visual fixture only; never uploaded as proof of real media.
final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
);
void main() {
  for (final dark in [false, true]) {
    for (final width in [320.0, 1000.0]) {
      testWidgets(
        'Cabecera pública: portada, avatar y carrusel, oscuro=$dark ancho=$width',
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
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: PublicProfileCard(
                        profile: const {
                          'firstName': 'Fixture',
                          'age': 25,
                          'career': 'Medicina',
                          'semester': 3,
                          'email': 'PRIVATE_EMAIL',
                          'dob': 'PRIVATE_DOB',
                          'card': 'PRIVATE_CARD',
                        },
                        photos: [
                          {'id': 'main', 'main': true, 'bytes': pixel},
                          {'id': 'cover', 'cover': true, 'bytes': pixel},
                          {'id': 'extra', 'bytes': pixel},
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final pager = tester.widget<PageView>(find.byType(PageView));
          expect(
            pager.childrenDelegate.estimatedChildCount,
            3,
          ); // cover + all other stored photos
          expect(find.byType(ClipOval), findsOneWidget);
          final avatar = tester.getRect(find.byType(ClipOval));
          final cover = tester.getRect(find.byType(PageView));
          expect(cover.width / cover.height, closeTo(16 / 9, .01));
          expect(avatar.width, 64);
          expect(avatar.top, lessThan(cover.bottom));
          expect(avatar.bottom, greaterThan(cover.bottom));
          expect(find.text('Fixture, 25'), findsOneWidget);
          expect(find.text('Medicina'), findsOneWidget);
          expect(find.text('Semestre 3'), findsOneWidget);
          expect(
            tester.getRect(find.text('Fixture, 25')).top,
            greaterThan(avatar.bottom),
          );
          expect(find.textContaining('PRIVATE_'), findsNothing);
          expect(find.text('Añadir más fotos'), findsNothing);
          expect(find.byIcon(Icons.add_rounded), findsNothing);
          expect(find.byIcon(Icons.edit_outlined), findsNothing);
          await tester.tap(find.byTooltip('Foto siguiente'));
          await tester.pumpAndSettle();
          expect(pager.controller!.page, 1);
          await tester.drag(
            find.byType(PageView),
            Offset(cover.width * .75, 0),
          );
          await tester.pumpAndSettle();
          expect(pager.controller!.page, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      'Editor móvil: añadir fotos visible antes de controles, oscuro=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProfilePhotosEditor(
                  profile: const {
                    'firstName': 'Fixture',
                    'age': 25,
                    'career': 'Arte',
                    'semester': 2,
                  },
                  photos: [
                    {'id': 'main', 'main': true, 'bytes': pixel},
                    {'id': 'cover', 'cover': true, 'bytes': pixel},
                  ],
                  enabled: true,
                  busy: false,
                  onGallery: () {},
                  onCamera: () {},
                  onSelect: (_, _) {},
                  onReplace: (_) {},
                  onRemove: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final add = find.text('Añadir más fotos');
        expect(add, findsOneWidget);
        expect(tester.getRect(add).bottom, lessThan(900));
        expect(
          tester.getRect(add).top,
          lessThan(tester.getRect(find.text('Organizar fotografías')).top),
        );
        expect(tester.widget<Icon>(find.byIcon(Icons.add_rounded)).size, 48);
        expect(find.byTooltip('Cambiar fotografía'), findsNothing);
        expect(
          tester
              .widget<PageView>(find.byType(PageView))
              .childrenDelegate
              .estimatedChildCount,
          2,
        );
        await tester.tap(find.text('Organizar fotografías'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Cambiar fotografía'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'Sin adicionales: solo portada; principal y portada pueden ser iguales, oscuro=$dark',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: ProfilePhotoHeader(
                profile: const {},
                photos: [
                  {'id': 'same', 'main': true, 'cover': true, 'bytes': pixel},
                ],
              ),
            ),
          ),
        );
        expect(
          tester
              .widget<PageView>(find.byType(PageView))
              .childrenDelegate
              .estimatedChildCount,
          1,
        );
        expect(find.byTooltip('Foto siguiente'), findsNothing);
        expect(find.byType(ClipOval), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'Añadir más fotos ofrece galería/cámara y respeta límite, oscuro=$dark',
      (tester) async {
        int gallery = 0, camera = 0;
        Widget action(bool full) => MaterialApp(
          theme: matchTheme(dark),
          home: Scaffold(
            body: AddMorePhotos(
              enabled: !full,
              full: full,
              onGallery: () => gallery++,
              onCamera: () => camera++,
            ),
          ),
        );
        await tester.pumpWidget(action(false));
        await tester.tap(find.text('Añadir más fotos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Seleccionar desde galería'));
        await tester.pumpAndSettle();
        expect(gallery, 1);
        expect(camera, 0);
        await tester.tap(find.text('Añadir más fotos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tomar fotografía'));
        await tester.pumpAndSettle();
        expect(camera, 1);
        await tester.pumpWidget(action(true));
        await tester.tap(find.text('Añadir más fotos'));
        await tester.pumpAndSettle();
        expect(find.text('Seleccionar desde galería'), findsNothing);
        expect(find.text('Límite de 4 fotos'), findsOneWidget);
      },
    );
  }
  testWidgets('Saludo mediano de 24 px seminegrita', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MatchHomeWelcome(
              firstName: 'Fixture',
              onDiscover: () {},
              onEdit: () {},
            ),
          ),
        ),
      ),
    );
    final text = tester.widget<Text>(find.text('Hola, Fixture ♡'));
    expect(text.style!.fontSize, 24);
    expect(text.style!.fontWeight, FontWeight.w600);
  });
}
