import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinderunimatch/admin_stage2_widgets.dart';
import 'package:tinderunimatch/match_theme.dart';
import 'package:tinderunimatch/match_visuals.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  for (final dark in [false, true]) {
    test('WCAG AA: pares semánticos, degradados y estados, oscuro=$dark', () {
      final t = matchTheme(dark), c = t.colorScheme;
      final pairs = [
        (c.onPrimary, c.primary),
        (c.onSecondary, c.secondary),
        (c.onTertiary, c.tertiary),
        (c.onPrimaryContainer, c.primaryContainer),
        (c.onSecondaryContainer, c.secondaryContainer),
        (c.onTertiaryContainer, c.tertiaryContainer),
        (c.onError, c.error),
        (c.onErrorContainer, c.errorContainer),
        (c.onSurface, c.surface),
        (c.onSurfaceVariant, c.surfaceContainerHighest),
        (c.onInverseSurface, c.inverseSurface),
        (c.onPrimaryFixed, c.primaryFixed),
        (c.onSecondaryFixed, c.secondaryFixed),
        (c.onTertiaryFixed, c.tertiaryFixed),
        (MatchColors.onSelected, MatchColors.selected),
        (MatchColors.onSelected, MatchColors.sessionExit(dark)),
        (c.onSurface, MatchColors.outgoingMessage(dark)),
        (c.error, c.surfaceContainerLow),
      ];
      for (final p in pairs) {
        expect(
          contrast(p.$1, p.$2),
          greaterThanOrEqualTo(4.5),
          reason: 'Foreground ${p.$1} background ${p.$2}',
        );
      }
      for (final bg in [
        ...MatchColors.background(dark, vivid: true),
        ...MatchColors.hero(dark),
        c.surfaceContainerLow,
        c.surfaceContainerHighest,
      ]) {
        expect(contrast(c.onSurface, bg), greaterThanOrEqualTo(4.5));
      }
      final inputOutline =
          t.inputDecorationTheme.enabledBorder!.borderSide.color;
      expect(
        contrast(inputOutline, c.surfaceContainerLow),
        greaterThanOrEqualTo(3),
      );
      expect(
        contrast(c.primary, c.surfaceContainerLow),
        greaterThanOrEqualTo(3),
      );
      expect(
        contrast(c.primary, MatchColors.outgoingMessage(dark)),
        greaterThanOrEqualTo(3),
      );
      final stops = MatchColors.actions(dark);
      for (var i = 0; i < stops.length - 1; i++) {
        for (var n = 0; n <= 100; n++) {
          expect(
            contrast(
              MatchColors.white,
              Color.lerp(stops[i], stops[i + 1], n / 100)!,
            ),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
      expect(
        contrast(
          MatchColors.darkText,
          Color.alphaBlend(
            MatchColors.night.withValues(alpha: .94),
            Colors.white,
          ),
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(
          c.onSurface,
          Color.alphaBlend(
            c.primaryContainer.withValues(alpha: .35),
            c.surface,
          ),
        ),
        greaterThanOrEqualTo(4.5),
      );
    });
    testWidgets('Los trazos administrativos se distinguen, oscuro=$dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: matchTheme(dark, administration: true),
          home: const Scaffold(),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      final series = adminGraphColors(context);
      expect(series.toSet(), hasLength(series.length));
      for (final color in series) {
        for (var index = 0; index < 6; index++) {
          expect(
            contrast(color, adminTint(context, index)),
            greaterThanOrEqualTo(3),
          );
        }
      }
    });
    for (final role in ['Usuario', 'Administrador']) {
      testWidgets('Componentes reales legibles: $role / oscuro=$dark', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(700, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: matchTheme(dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    Text(role),
                    FilledButton(
                      onPressed: () {},
                      child: const Text('Acción principal'),
                    ),
                    FilledButton.tonal(
                      onPressed: () {},
                      child: const Text('Acción tonal'),
                    ),
                    OutlinedButton(
                      onPressed: () {},
                      child: const Text('Acción secundaria'),
                    ),
                    FilterChip(
                      label: const Text('Filtro seleccionado'),
                      selected: true,
                      onSelected: (_) {},
                    ),
                    FilterChip(
                      label: const Text('Filtro normal'),
                      selected: false,
                      onSelected: (_) {},
                    ),
                    ChoiceChip(
                      label: const Text('Opción seleccionada'),
                      selected: true,
                      onSelected: (_) {},
                    ),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: true,
                          label: Text('Segmento activo'),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text('Segmento normal'),
                        ),
                      ],
                      selected: const {true},
                      onSelectionChanged: (_) {},
                    ),
                    ListTile(
                      selected: true,
                      title: const Text('Fila seleccionada'),
                    ),
                    CompactDropdown<String>(
                      initialValue: 'a',
                      items: const [
                        DropdownMenuItem(
                          value: 'a',
                          child: Text('Valor seleccionado'),
                        ),
                        DropdownMenuItem(
                          value: 'b',
                          child: Text('Otra opción'),
                        ),
                      ],
                      onChanged: (_) {},
                    ),
                    const TextField(
                      decoration: InputDecoration(
                        labelText: 'Campo legible',
                        hintText: 'Escribe aquí',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Color ink(String text) {
          final rich = find.descendant(
            of: find.text(text),
            matching: find.byType(RichText),
          );
          return tester.widget<RichText>(rich.first).text.style!.color!;
        }

        for (final label in [
          'Acción principal',
          'Acción tonal',
          'Filtro seleccionado',
          'Opción seleccionada',
          'Segmento activo',
          'Fila seleccionada',
          'Valor seleccionado',
        ]) {
          expect(ink(label), MatchColors.onSelected, reason: label);
        }
        for (final label in [
          'Acción secundaria',
          'Filtro normal',
          'Segmento normal',
        ]) {
          expect(
            ink(label),
            matchTheme(dark).colorScheme.onSurface,
            reason: label,
          );
        }
        await tester.tap(find.text('Valor seleccionado'));
        await tester.pumpAndSettle();
        expect(ink('Otra opción'), matchTheme(dark).colorScheme.onSurface);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
