import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/main.dart';
import 'package:tinderunimatch/settings_pages.dart';

void main() {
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
        expect(hidden(), [true, true, true]);
        await tester.tap(find.byTooltip('Mostrar contraseña actual'));
        await tester.pump();
        expect(hidden(), [false, true, true]);
        await tester.tap(find.byTooltip('Mostrar nueva contraseña'));
        await tester.pump();
        expect(hidden(), [false, false, true]);
        expect(
          tester
              .widgetList<EditableText>(find.byType(EditableText))
              .every((field) => !field.autocorrect && !field.enableSuggestions),
          isTrue,
        );
        await tester.tap(find.byTooltip('Ocultar contraseña actual'));
        await tester.pump();
        expect(hidden(), [true, false, true]);
        await tester.tap(find.byTooltip('Ocultar nueva contraseña'));
        await tester.pump();
        expect(hidden(), [true, true, true]);
      },
    );
  }
}
