import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/match_visuals.dart';
import 'package:tinderunimatch/student_home.dart';

import 'profile_editor_save_test.dart' show FormFixtureRepository;

class VisibilityFixture extends FormFixtureRepository {
  @override
  Future<void> setVisible(bool visible) async {
    fields = {...fields, 'visible': visible};
  }
}

void main() {
  for (final dark in [true, false]) {
    for (final width in [360.0, 1000.0]) {
      testWidgets(
        'Perfil alineado, fecha compacta y acciones al final: $dark / $width',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final store = FormFixtureRepository();
          await tester.pumpWidget(
            MaterialApp(
              theme: matchTheme(dark),
              home: Scaffold(
                backgroundColor: Colors.transparent,
                body: MatchPageBackground(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: ProfileEditor(
                          repository: store,
                          mediaBuilder: (_, _) => const SizedBox(
                            key: ValueKey('media-marker'),
                            height: 80,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final save = find.byKey(const ValueKey('profile-save')),
              preview = find.byKey(const ValueKey('profile-preview')),
              date = find.byKey(const ValueKey('profile-date'));
          expect(tester.getSize(save).width, lessThanOrEqualTo(220));
          expect(tester.getSize(preview).width, lessThanOrEqualTo(220));
          expect(tester.getSize(date).width, lessThanOrEqualTo(230));
          expect(
            tester.getTopLeft(save).dy,
            greaterThan(
              tester
                  .getBottomLeft(find.byKey(const ValueKey('media-marker')))
                  .dy,
            ),
          );
          expect(
            tester.getTopLeft(preview).dy,
            greaterThan(tester.getBottomLeft(save).dy),
          );
          if (width >= 600) {
            expect(
              tester.getTopLeft(date).dy,
              closeTo(tester.getTopLeft(find.byTooltip('Género')).dy, 2),
            );
          }
          final first = tester.getRect(find.byType(TextFormField).at(0)),
              last = tester.getRect(find.byType(TextFormField).at(1));
          if (width >= 600) {
            expect(first.top, closeTo(last.top, 1));
            expect(first.width, closeTo(last.width, 1));
          } else {
            expect(first.left, closeTo(last.left, 1));
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'Actualizar visibilidad no pierde los textos todavía en edición',
    (tester) async {
      final store = VisibilityFixture();
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(false),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileEditor(
                repository: store,
                mediaBuilder: (_, _) => const SizedBox(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final career = find.byKey(const ValueKey('own-career'));
      await tester.ensureVisible(career);
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: career,
          matching: find.text(store.fields['career'] as String),
        ),
        findsOneWidget,
      );
      expect(store.writes, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
