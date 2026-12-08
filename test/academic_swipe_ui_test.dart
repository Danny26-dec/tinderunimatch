import 'dart:ui' show PointerDeviceKind;

import 'package:tinderunimatch/profile_preview.dart';

import 'profile_media_ui_test.dart' as fixtures;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/academic_preferences.dart';
import 'package:tinderunimatch/discovery_swipe.dart';
import 'package:tinderunimatch/match_theme.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'Deslizar derecha/izquierda vota una vez y espera confirmacion del servidor, dark=$dark',
      (t) async {
        final votes = <String>[], pending = Completer<void>();
        await t.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 320,
                  height: 380,
                  child: DiscoverySwipe(
                    onVote: (kind) {
                      votes.add(kind);
                      return pending.future;
                    },
                    child: const Card(
                      child: SizedBox.expand(child: Text('Candidato recibido')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final card = find.byType(DiscoverySwipe);
        await t.drag(card, const Offset(160, 0));
        await t.pump();
        expect(votes, ['match']);
        await t.drag(card, const Offset(-160, 0));
        await t.pump();
        expect(votes, ['match']);
        pending.complete();
        await t.pumpAndSettle();
        expect(find.text('Candidato recibido'), findsOneWidget);
        await t.drag(card, const Offset(-160, 0));
        await t.pumpAndSettle();
        expect(votes, ['match', 'pass']);
        await t.drag(card, const Offset(0, 140));
        await t.pumpAndSettle();
        expect(votes.length, 2);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'Carreras: busca sin tildes, evita duplicado seleccionado y Otros al final, dark=$dark',
      (t) async {
        String? selected;
        var others = 0;
        final choices = <String>['Medicina'];
        await t.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: CareerInterestPicker(
                careers: const ['Ingeniería', 'Medicina'],
                selected: choices,
                onAdd: (v) {
                  selected = v;
                  choices.add(v);
                },
                onRemove: choices.remove,
                onOther: () => others++,
              ),
            ),
          ),
        );
        await t.tap(find.byKey(const Key('career-interest-dropdown')));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'ingenieria');
        await t.pump();
        expect(find.text('Ingeniería'), findsOneWidget);
        expect(find.text('Medicina'), findsNothing);
        expect(find.text('Otros'), findsOneWidget);
        await t.tap(find.text('Ingeniería'));
        await t.pumpAndSettle();
        expect(selected, 'Ingeniería');
        await t.enterText(find.byType(TextField), '');
        await t.pump();
        expect(choices, contains('Ingeniería'));
        await t.tap(find.text('Medicina'));
        await t.pump();
        expect(choices, isNot(contains('Medicina')));
        await t.tap(find.text('Otros'));
        await t.pumpAndSettle();
        expect(others, 1);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('Mouse, indicador y arrastres cortos sin voto accidental', (
    t,
  ) async {
    final votes = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 350,
              child: DiscoverySwipe(
                onVote: (k) async {
                  votes.add(k);
                },
                child: const Card(
                  child: SizedBox.expand(child: Text('Real candidate fixture')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final target = find.byType(DiscoverySwipe), start = t.getCenter(target);
    await t.drag(target, const Offset(35, 0));
    await t.pumpAndSettle();
    expect(votes, isEmpty);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: start);
    await mouse.down(start);
    await mouse.moveBy(const Offset(45, 0));
    await mouse.moveBy(const Offset(120, 0));
    await t.pump();
    expect(find.text('MATCH ♡'), findsOneWidget);
    expect(votes, isEmpty);
    await mouse.up();
    await t.pumpAndSettle();
    expect(votes, ['match']);
    await mouse.removePointer();
  });
  testWidgets(
    'Arrastrar fotos en Descubrir vota; flechas cambian foto sin votar',
    (t) async {
      final votes = <String>[];
      await t.pumpWidget(
        MaterialApp(
          theme: matchTheme(true),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: DiscoverySwipe(
                  onVote: (k) async {
                    votes.add(k);
                  },
                  child: PublicProfileCard(
                    profile: const {
                      'firstName': 'QA',
                      'age': 22,
                      'career': 'Medicina',
                    },
                    swipePhotos: false,
                    photos: [
                      {'id': 'a', 'bytes': fixtures.pixel},
                      {'id': 'b', 'bytes': fixtures.pixel},
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.drag(find.byType(PageView), const Offset(160, 0));
      await t.pumpAndSettle();
      expect(votes, ['match']);
      await t.tap(find.byTooltip('Foto siguiente'));
      await t.pumpAndSettle();
      expect(votes.length, 1);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Fallo del voto conserva tarjeta y permite reintentar', (
    t,
  ) async {
    var calls = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 350,
              child: DiscoverySwipe(
                onVote: (k) async {
                  calls++;
                  throw StateError('isolated request failure');
                },
                child: const Card(
                  child: SizedBox.expand(child: Text('Conservar candidato')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.drag(find.byType(DiscoverySwipe), const Offset(160, 0));
    await t.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Conservar candidato'), findsOneWidget);
    expect(find.text('No se guardó el voto. Reintenta.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
