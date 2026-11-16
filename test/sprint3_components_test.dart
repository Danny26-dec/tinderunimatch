import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/insights_pages.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/chat_attachments.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Estadísticas sin datos ficticios y adaptables $dark', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: InsightDataView(
                data: {
                  'counts': {'messages': 23},
                  'charts': {
                    'messageTypes': [
                      {'label': 'image', 'count': 5},
                      {'label': 'text', 'count': 18},
                    ],
                  },
                  'eventCoverage': {
                    'complete': false,
                    'note': 'Conciliación pendiente',
                  },
                  'source': 'Emulador aislado',
                },
              ),
            ),
          ),
        ),
      );
      expect(find.text('23'), findsOneWidget);
      expect(find.text('Mensajes'), findsOneWidget);
      expect(find.text('Conciliación pendiente'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('Reportes operativos: filtros y generación $dark', (
      tester,
    ) async {
      final calls = <String>[];
      Future<Map<String, dynamic>> request(
        String p,
        Map<String, dynamic> b,
      ) async {
        calls.add(p);
        if (p.endsWith('/list')) return {'items': []};
        return {
          'id': List.filled(64, 'a').join(),
          'metadata': {
            'actorLabel': 'QA aislado',
            'createdAt': '2026-11-16T14:00:00Z',
          },
          'data': {
            'counts': {'reports': 7},
            'charts': {},
          },
        };
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: Scaffold(
            body: SingleChildScrollView(
              child: GeneratedReportsPage(
                advanced: false,
                pdfOnly: false,
                request: request,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Categoría del informe'), findsWidgets);
      expect(find.text('Exportar PDF'), findsNothing);
      await tester.ensureVisible(find.text('Generar vista previa'));
      await tester.tap(find.text('Generar vista previa'));
      await tester.pumpAndSettle();
      expect(calls.where((x) => x.endsWith('/create')).length, 1);
      expect(find.text('7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('Adjunto retirado protege información $dark', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark),
          home: const Scaffold(
            body: ChatAttachmentBubble(
              message: {
                'attachmentRemoved': true,
                'type': 'file',
                'name': 'No revelar',
              },
            ),
          ),
        ),
      );
      expect(
        find.text('Adjunto retirado por eliminación de cuenta'),
        findsOneWidget,
      );
      expect(find.text('No revelar'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
