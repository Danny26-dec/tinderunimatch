import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tinderunimatch/media_uploader.dart';
import 'package:tinderunimatch/match_theme.dart';

import 'profile_media_ui_test.dart' as fixtures;

void main() {
  for (final camera in [false, true]) {
    testWidgets(
      'Cuenta sin perfil: ${camera ? 'cámara' : 'galería'}, vista previa obligatoria y persistencia reflejada',
      (t) async {
        var uploads = 0;
        bool? source;
        await t.pumpWidget(
          MaterialApp(
            theme: matchTheme(camera),
            home: Scaffold(
              body: SingleChildScrollView(
                child: MediaUploader(
                  profileReady: false,
                  verificationStatus: 'not_submitted',
                  onChanged: () async {},
                  request: (path, body) async => path == '/media/status'
                      ? {'ready': true}
                      : {
                          'items': uploads == 0
                              ? []
                              : [
                                  {'id': '1' * 32, 'main': true, 'cover': true},
                                ],
                        },
                  readImage: (path, body) async => fixtures.pixel,
                  pickImage: (value) async {
                    source = value;
                    return XFile.fromData(
                      fixtures.pixel,
                      mimeType: 'image/png',
                      name: 'isolated-only.png',
                    );
                  },
                  upload: (path, bytes, id, {replaceId}) async {
                    expect(path, '/media/photo');
                    expect(id.length, 32);
                    uploads++;
                    return {'ok': true};
                  },
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.ensureVisible(find.byTooltip('Añadir foto'));
        await t.tap(find.byTooltip('Añadir foto'));
        await t.pumpAndSettle();
        await t.tap(
          find
              .text(camera ? 'Tomar fotografía' : 'Seleccionar desde galería')
              .last,
        );
        await t.pumpAndSettle();
        expect(source, camera);
        expect(uploads, 0);
        expect(find.text('Guardar fotografía'), findsOneWidget);
        await t.tap(find.text('Guardar fotografía'));
        await t.pumpAndSettle();
        expect(uploads, 1);
        expect(find.text('1 / 4'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
