import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/profile_preview.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'HU-38/39: coincidencias legibles sin DOB privado, oscuro=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: PublicProfileCard(
                  profile: {
                    'firstName': 'Fixture local',
                    'age': 25,
                    'career': 'Medicina',
                    'dob': '2000-05-17',
                    'email': 'private@example.test',
                    'sameBirthday': true,
                    'sameZodiac': true,
                    'sharedZodiac': 'Tauro',
                  },
                  photos: [],
                ),
              ),
            ),
          ),
        );
        expect(find.text('Fixture local, 25 años'), findsOneWidget);
        expect(find.text('Cumpleaños en común'), findsOneWidget);
        expect(find.text('Mismo signo · Tauro'), findsOneWidget);
        expect(find.textContaining('2000-05-17'), findsNothing);
        expect(find.textContaining('private@example.test'), findsNothing);
        for (final label in ['Cumpleaños en común', 'Mismo signo · Tauro']) {
          final rich = find.descendant(
            of: find.text(label),
            matching: find.byType(RichText),
          );
          expect(
            tester.widget<RichText>(rich.first).text.style?.color,
            MatchColors.onSelected,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
