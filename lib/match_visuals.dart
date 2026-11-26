import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'match_theme.dart';

class MatchPageBackground extends StatelessWidget {
  const MatchPageBackground({
    super.key,
    required this.child,
    this.administration = false,
  });
  final Widget child;
  final bool administration;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: MatchColors.background(
          Theme.of(context).brightness == Brightness.dark,
          vivid: !administration,
        ),
      ),
    ),
    child: child,
  );
}

class ProfileSection extends StatelessWidget {
  const ProfileSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    icon,
                    size: 19,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

class ProfileActions extends StatelessWidget {
  const ProfileActions({
    super.key,
    required this.onSave,
    required this.onPreview,
  });
  final VoidCallback? onSave, onPreview;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            key: const ValueKey('profile-save'),
            onPressed: onSave,
            icon: const Icon(Icons.check, size: 20),
            label: const Text('Guardar perfil'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const ValueKey('profile-preview'),
            onPressed: onPreview,
            icon: const Icon(Icons.visibility_outlined, size: 20),
            label: const Text('Vista previa'),
          ),
        ],
      ),
    ),
  );
}

List<Color> matchActionColors(BuildContext context) =>
    MatchColors.actions(Theme.of(context).brightness == Brightness.dark);

class MatchBrand extends StatelessWidget {
  const MatchBrand({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final side = compact ? 38.0 : 46.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: side,
          height: side,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 14 : 18),
            gradient: LinearGradient(colors: matchActionColors(context)),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.shadow
                    .withValues(alpha: .15),
                offset: const Offset(0, 3),
                blurRadius: 8,
              ),
            ],
          ),
          child: Icon(
            Icons.favorite_rounded,
            color: MatchColors.white,
            size: side * 0.57,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MatchU',
                style: TextStyle(
                  fontSize: compact ? 27 : 30,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.6,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'CONEXIONES UNIVERSITARIAS',
                maxLines: 2,
                style: TextStyle(
                  fontSize: compact ? 8 : 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class GradientAction extends StatelessWidget {
  const GradientAction({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
  });
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: onPressed == null
                ? [
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                  ]
                : matchActionColors(context),
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          hoverColor: MatchColors.night.withValues(alpha: .12),
          focusColor: MatchColors.night.withValues(alpha: .24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: onPressed == null
                        ? Theme.of(context).colorScheme.onSurface
                        : MatchColors.onSelected,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: onPressed == null
                          ? Theme.of(context).colorScheme.onSurface
                          : MatchColors.onSelected,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class MatchWordmark extends StatelessWidget {
  const MatchWordmark({super.key, this.size = 32, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = onDark ? MatchColors.white : theme.colorScheme.onSurface;
    final accent = onDark || theme.brightness == Brightness.dark
        ? MatchColors.luminous
        : MatchColors.rose;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.favorite_border_rounded, color: accent, size: size * 1.2),
        SizedBox(width: size * .22),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Match',
                  style: TextStyle(color: ink),
                ),
                TextSpan(
                  text: 'U',
                  style: TextStyle(color: accent),
                ),
              ],
            ),
            semanticsLabel: 'MatchU',
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w900,
              letterSpacing: -size * .045,
              height: 1.05,
            ),
          ),
        ),
      ],
    );
  }
}

class MatchWaves extends StatelessWidget {
  const MatchWaves({super.key, required this.child, this.intensity = .25});

  final Widget child;
  final double intensity;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _MatchWavesPainter(intensity), child: child);
}

class _MatchWavesPainter extends CustomPainter {
  const _MatchWavesPainter(this.intensity);

  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final depth = math.min(h * .52, 132.0);
    final wave = Path()
      ..moveTo(0, h - depth)
      ..cubicTo(
        w * .31,
        h - depth * .04,
        w * .40,
        h - depth * 1.08,
        w * .72,
        h - depth * .44,
      )
      ..quadraticBezierTo(w * .90, h, w, h - depth * .54)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = LinearGradient(
          colors: [
            MatchColors.rose.withValues(alpha: intensity),
            MatchColors.nightPurple.withValues(alpha: intensity * .66),
          ],
        ).createShader(Offset.zero & size),
    );
    final ribbon = Path()
      ..moveTo(0, h - depth * .60)
      ..cubicTo(
        w * .33,
        h - depth * .03,
        w * .52,
        h + depth * .13,
        w,
        h - depth * .64,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      ribbon,
      Paint()..color = MatchColors.nightRose.withValues(alpha: intensity * .54),
    );
  }

  @override
  bool shouldRepaint(covariant _MatchWavesPainter oldDelegate) =>
      oldDelegate.intensity != intensity;
}

class MatchAuthShell extends StatelessWidget {
  const MatchAuthShell({super.key, required this.child, this.showIntro = true});
  final Widget child;
  final bool showIntro;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final theme = Theme.of(context);
      final dark = theme.brightness == Brightness.dark;
      final wide = showIntro && box.maxWidth >= 820;
      final padding = EdgeInsets.symmetric(
        horizontal: wide ? 36 : 14,
        vertical: wide ? 28 : 16,
      );
      final art = Image.asset(
        'assets/matchu-campus.png',
        height: wide ? 245 : 118,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
      final form = Container(
        width: double.infinity,
        padding: EdgeInsets.all(wide ? 30 : 20),
        decoration: BoxDecoration(
          color: dark ? MatchColors.nightSurface : MatchColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: (dark ? MatchColors.luminous : MatchColors.selected)
                .withValues(alpha: dark ? .34 : .15),
          ),
          boxShadow: [
            BoxShadow(
              color: MatchColors.selected.withValues(alpha: dark ? .23 : .13),
              blurRadius: 36,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: MatchWordmark(size: 36)),
            const SizedBox(height: 22),
            child,
          ],
        ),
      );
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-.85, -.65),
            radius: 1.55,
            colors: dark
                ? const [
                    MatchColors.nightCard,
                    MatchColors.night,
                    MatchColors.night,
                  ]
                : const [
                    MatchColors.pink,
                    MatchColors.white,
                    MatchColors.lilac,
                  ],
          ),
        ),
        child: MatchWaves(
          intensity: dark ? .45 : .26,
          child: SingleChildScrollView(
            padding: padding,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: box.hasBoundedHeight
                    ? math.max(0, box.maxHeight - padding.vertical)
                    : 0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1090 : 440),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(
                              flex: 11,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!dark) ...[
                                      const MatchWordmark(size: 46),
                                      const SizedBox(height: 23),
                                    ],
                                    Text(
                                      'Conecta con alguien\nque te entienda.',
                                      style: theme.textTheme.headlineLarge
                                          ?.copyWith(
                                            fontSize: 48,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -1.7,
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Un nuevo semestre. Nuevas personas.\nQuizás una conexión especial.',
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    const SizedBox(height: 10),
                                    Center(child: art),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 40),
                            Expanded(flex: 10, child: form),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            form,
                            if (showIntro) ...[const SizedBox(height: 10), art],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Intrinsic-width option button; the arrow stays next to the selected label.
class CompactDropdown<T> extends StatelessWidget {
  const CompactDropdown({
    super.key,
    this.initialValue,
    this.decoration,
    this.items,
    this.onChanged,
    this.backgroundColor,
  });
  final T? initialValue;
  final InputDecoration? decoration;
  final List<DropdownMenuItem<T>>? items;
  final ValueChanged<T?>? onChanged;
  final Color? backgroundColor;
  @override
  Widget build(BuildContext context) {
    final options = items ?? [];
    final selected = options
        .where((item) => item.value == initialValue)
        .firstOrNull;
    final colors = Theme.of(context).colorScheme;
    final highlighted = selected != null && backgroundColor == null;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: math.min(360, MediaQuery.sizeOf(context).width - 40),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (decoration?.labelText != null)
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 6),
                child: Text(
                  decoration!.labelText!,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            PopupMenuButton<T>(
              enabled: onChanged != null,
              tooltip: decoration?.labelText ?? 'Seleccionar opción',
              position: PopupMenuPosition.under,
              onSelected: (value) => onChanged?.call(value),
              itemBuilder: (_) => [
                for (final item in options)
                  PopupMenuItem<T>(
                    value: item.value,
                    enabled: item.enabled,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: item.value == initialValue
                            ? MatchColors.selected
                            : colors.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          color: item.value == initialValue
                              ? MatchColors.onSelected
                              : colors.onSurface,
                        ),
                        child: item.child,
                      ),
                    ),
                  ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color:
                      backgroundColor ??
                      (highlighted ? MatchColors.selected : colors.surface),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          color: highlighted
                              ? MatchColors.onSelected
                              : colors.onSurface,
                        ),
                        child: selected?.child ?? const Text('Seleccionar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.expand_more,
                      size: 21,
                      color: highlighted
                          ? MatchColors.onSelected
                          : colors.onSurface,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
