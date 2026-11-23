import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/chat_attachments.dart';
import 'package:tinderunimatch/chat_dock.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/social_unread.dart';

void main() {
  testWidgets('La altura visible Web complementa el inset y no lo suma', (
    tester,
  ) async {
    const size = Size(320, 560);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final visual = StreamController<double?>();
    addTearDown(visual.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: size,
              viewInsets: const EdgeInsets.only(bottom: 125),
            ),
            child: Scaffold(
              resizeToAvoidBottomInset: false,
              body: ChatDock(
                messages: const SizedBox(),
                composer: const SizedBox(height: 48, key: Key('bar')),
                viewportBottom: visual.stream,
              ),
            ),
          ),
        ),
      ),
    );
    visual.add(420);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byKey(const Key('bar'))).dy, 420);
  });
  for (final dark in [false, true]) {
    testWidgets(
      'El compositor sigue el borde visible del chat en ambos sentidos, oscuro=$dark',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        for (final size in [
          const Size(320, 570),
          const Size(650, 320),
          const Size(1100, 740),
        ]) {
          await tester.binding.setSurfaceSize(size);
          for (final count in [0, 2, 75]) {
            double keyboard = 0;
            late StateSetter update;
            await tester.pumpWidget(
              MaterialApp(
                theme: matchTheme(dark),
                home: StatefulBuilder(
                  builder: (context, setState) {
                    update = setState;
                    return MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        viewInsets: EdgeInsets.only(bottom: keyboard),
                        padding: EdgeInsets.only(
                          bottom: keyboard == 0 ? 12 : 0,
                        ),
                      ),
                      child: Scaffold(
                        resizeToAvoidBottomInset: false,
                        appBar: AppBar(title: const Text('Conversación local')),
                        body: ChatDock(
                          messages: ListView.builder(
                            key: const Key('mensajes'),
                            itemCount: count,
                            itemBuilder: (_, i) =>
                                SizedBox(height: 38, child: Text('Mensaje $i')),
                          ),
                          composer: const ChatAttachmentComposer(
                            matchId: 'local',
                            input: TextField(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
            await tester.pumpAndSettle();
            final field = find.byType(TextField);
            final closed = tester.getBottomLeft(field).dy;
            expect(closed, closeTo(size.height - 12, 2));
            if (count == 75) {
              await tester.drag(
                find.byKey(const Key('mensajes')),
                const Offset(0, -120),
              );
              await tester.pumpAndSettle();
              expect(tester.getBottomLeft(field).dy, closed);
            }
            update(() => keyboard = 134);
            await tester.pumpAndSettle();
            expect(
              tester.getBottomLeft(field).dy,
              closeTo(size.height - keyboard, 2),
            );
            for (final label in ['Adjuntar', 'Grabar audio']) {
              expect(find.byTooltip(label), findsOneWidget);
              expect(
                tester.getBottomLeft(find.byTooltip(label)).dy,
                lessThanOrEqualTo(size.height - keyboard),
              );
            }
            update(() => keyboard = 0);
            await tester.pumpAndSettle();
            expect(tester.getBottomLeft(field).dy, closed);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  }

  test('Los mensajes propios y los recibos de lectura no generan puntos pendientes', () {
    final stamp = Timestamp(7, 50);
    final match = <String, dynamic>{
      'active': true,
      'lastReceivedAt': {'receptor': stamp},
    };
    expect(hasUnreadChat(match, 'remitente'), isFalse);
    expect(hasUnreadChat(match, 'receptor'), isTrue);
    match['receipts'] = {
      'receptor': {'readThrough': stamp},
    };
    expect(hasUnreadChat(match, 'receptor'), isFalse);
    match.remove('receipts');
    match['active'] = false;
    expect(hasUnreadChat(match, 'receptor'), isFalse);
  });

  testWidgets('El punto superior derecho no altera el tamaño del icono', (
    tester,
  ) async {
    Future<void> paint(bool unread) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SocialTabIcon(icon: Icons.chat_outlined, unread: unread),
        ),
      ),
    );
    await paint(false);
    final original = tester.getRect(find.byType(SocialTabIcon));
    await paint(true);
    expect(tester.getRect(find.byType(SocialTabIcon)), original);
    expect(tester.getSize(find.byType(SocialUnreadDot)), const Size.square(8));
    expect(
      tester.getTopRight(find.byType(SocialUnreadDot)),
      original.topRight + const Offset(2, -2),
    );
  });
}
