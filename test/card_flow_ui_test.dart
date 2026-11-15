import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/backend.dart';
import 'package:tinderunimatch/card_review_dialog.dart';
import 'package:tinderunimatch/media_uploader.dart';
import 'package:tinderunimatch/main.dart';

// Local widget fixtures only. No real request, Cloudinary upload or approval occurs.
class ReviewFixture implements CardReviewGateway {
  int opens = 0;
  bool failFirst = false;
  String status = 'pending';
  final decisions = <String>[];
  Uint8List get bytes =>
      File('test/fixtures/card-preview.png').readAsBytesSync();
  @override
  Future<CardEvidence> open(String id) async {
    opens++;
    if (failFirst && opens == 1) {
      throw const ApiException('Carga temporalmente no disponible');
    }
    return CardEvidence(
      bytes: bytes,
      status: status,
      proofId: status == 'pending' ? 'isolated-proof' : null,
    );
  }

  @override
  Future<void> decide(String id, String status, String reason) async {
    decisions.add(status);
  }
}

void main() {
  testWidgets(
    'Carnet pendiente permite galería y cámara; aprobado queda protegido',
    (tester) async {
      int camera = 0, gallery = 0;
      Widget buttons(String status) => MaterialApp(
        home: Scaffold(
          body: CardCaptureButtons(
            ready: true,
            busy: false,
            profileReady: true,
            status: status,
            onCamera: () => camera++,
            onGallery: () => gallery++,
          ),
        ),
      );
      await tester.pumpWidget(buttons('pending'));
      await tester.tap(find.text('Fotografiar carnet'));
      await tester.tap(find.text('Seleccionar desde galería'));
      expect(camera, 1);
      expect(gallery, 1);
      await tester.pumpWidget(buttons('approved'));
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
    },
  );
  Future<void> open(WidgetTester tester, ReviewFixture gateway) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: matchTheme(true),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<bool>(
                context: ctx,
                builder: (_) => CardReviewDialog(
                  id: 'isolated-request',
                  pending: true,
                  gateway: gateway,
                ),
              ),
              child: const Text('Revisar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Imagen abierta habilita aprobación en pantalla pequeña sin depender de frameBuilder',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final gateway = ReviewFixture();
      await open(tester, gateway);
      await tester.tap(find.text('Aprobar carnet'));
      await tester.pumpAndSettle();
      expect(gateway.decisions, ['approved']);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Rechazo requiere motivo y envía una sola decisión', (
    tester,
  ) async {
    final gateway = ReviewFixture();
    await open(tester, gateway);
    await tester.tap(find.text('Rechazar carnet'));
    await tester.pump();
    expect(gateway.decisions, isEmpty);
    expect(find.text('Indica el motivo del rechazo.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Prueba aislada de rechazo');
    await tester.tap(find.text('Rechazar carnet'));
    await tester.pumpAndSettle();
    expect(gateway.decisions, ['rejected']);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Fallo de imagen permite reintentar dentro del diálogo', (
    tester,
  ) async {
    final gateway = ReviewFixture()..failFirst = true;
    await open(tester, gateway);
    await tester.tap(find.text('Reintentar abrir carnet'));
    await tester.pumpAndSettle();
    expect(gateway.opens, 2);
    expect(find.text('Aprobar carnet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Solicitud sustituida no permite aprobar ni rechazar desde una lista vieja',
    (tester) async {
      final gateway = ReviewFixture()..status = 'superseded';
      await open(tester, gateway);
      expect(find.text('Aprobar carnet'), findsNothing);
      expect(find.text('Rechazar carnet'), findsNothing);
      expect(gateway.decisions, isEmpty);
    },
  );
}
