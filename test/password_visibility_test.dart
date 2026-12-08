import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/match_visuals.dart';
import 'package:tinderunimatch/settings_pages.dart';

void main() {
  test('El icono refleja si el texto está oculto', () {
    expect(passwordVisibilityIcon(true), Icons.visibility_off_outlined);
    expect(passwordVisibilityIcon(false), Icons.visibility_outlined);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'Ojos independientes y ocultos por defecto: ${dark ? 'Romantic Night' : 'Sweet Love'}',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(theme: matchTheme(dark), home: const PasswordPage()),
        );
        List<bool> hidden() => tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((e) => e.obscureText)
            .toList();
        List<IconData?> eyes() => tester
            .widgetList<IconButton>(find.byType(IconButton))
            .map((button) => (button.icon as Icon).icon)
            .toList();
        expect(hidden(), [true, true, true]);
        expect(eyes(), [
          Icons.visibility_off_outlined,
          Icons.visibility_off_outlined,
        ]);
        await tester.tap(find.byTooltip('Mostrar contraseña actual'));
        await tester.pump();
        expect(hidden(), [false, true, true]);
        expect(eyes(), [
          Icons.visibility_outlined,
          Icons.visibility_off_outlined,
        ]);
        await tester.tap(find.byTooltip('Mostrar nueva contraseña'));
        await tester.pump();
        expect(hidden(), [false, false, true]);
        expect(eyes(), [
          Icons.visibility_outlined,
          Icons.visibility_outlined,
        ]);
        expect(
          tester
              .widgetList<EditableText>(find.byType(EditableText))
              .every((field) => !field.autocorrect && !field.enableSuggestions),
          isTrue,
        );
        await tester.tap(find.byTooltip('Ocultar contraseña actual'));
        await tester.pump();
        expect(hidden(), [true, false, true]);
        expect(eyes(), [
          Icons.visibility_off_outlined,
          Icons.visibility_outlined,
        ]);
        await tester.tap(find.byTooltip('Ocultar nueva contraseña'));
        await tester.pump();
        expect(hidden(), [true, true, true]);
        expect(eyes(), [
          Icons.visibility_off_outlined,
          Icons.visibility_off_outlined,
        ]);
      },
    );
  }
}
