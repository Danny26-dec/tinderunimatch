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
  const MatchBrand({super.key, this.compact = false, this.campus = false});
  final bool compact, campus;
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
                campus
                    ? 'TU CAMPUS. TU GENTE. TU HISTORIA.'
                    : 'CONEXIONES UNIVERSITARIAS',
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

class MatchAuthShell extends StatelessWidget {
  const MatchAuthShell({super.key, required this.child, this.showIntro = true});
  final Widget child;
  final bool showIntro;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final theme = Theme.of(context);
      final wide = showIntro && box.maxWidth >= 820;
      final short = !wide && box.maxHeight < 650;
      final padding = EdgeInsets.symmetric(
        horizontal: wide ? 32 : 16,
        vertical: short ? 12 : 20,
      );
      final intro = Column(
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          const MatchBrand(campus: true),
          if (showIntro) ...[
            SizedBox(
              height: wide
                  ? 25
                  : short
                  ? 10
                  : 14,
            ),
            Text(
              'Conecta con alguien\nque te entienda.',
              textAlign: wide ? TextAlign.start : TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                fontSize: wide
                    ? 44
                    : short
                    ? 25
                    : 28,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Un nuevo semestre. Nuevas personas.\nQuizás una conexión especial.',
              textAlign: wide ? TextAlign.start : TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (wide) ...[
            const SizedBox(height: 18),
            const SizedBox(width: 254, child: CampusCards()),
          ],
        ],
      );
      final form = Card(
        margin: EdgeInsets.zero,
        elevation: 5,
        shadowColor: theme.colorScheme.shadow.withValues(alpha: .16),
        child: Padding(padding: EdgeInsets.all(wide ? 26 : 18), child: child),
      );
      return SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: box.hasBoundedHeight
                ? math.max(0, box.maxHeight - padding.vertical)
                : 0,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 904 : 440),
              child: wide
                  ? Row(
                      children: [
                        Expanded(child: intro),
                        const SizedBox(width: 36),
                        Expanded(child: form),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        intro,
                        SizedBox(height: short ? 12 : 18),
                        form,
                      ],
                    ),
            ),
          ),
        ),
      );
    },
  );
}

class CampusCards extends StatelessWidget {
  const CampusCards({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? MatchColors.nightSurface : MatchColors.white;
    Widget card(IconData icon, {required bool front}) => Container(
      width: 88,
      height: 116,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: LinearGradient(
                  colors: front
                      ? matchActionColors(context)
                      : dark
                      ? const [MatchColors.nightCard, MatchColors.plum]
                      : const [MatchColors.lilac, MatchColors.pink],
                ),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: front ? 43 : 37,
                  color: front
                      ? MatchColors.white
                      : dark
                      ? MatchColors.luminous
                      : MatchColors.rose,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 46,
            height: 4,
            decoration: BoxDecoration(
              color: dark ? MatchColors.nightCard : MatchColors.pink,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 31,
            height: 4,
            decoration: BoxDecoration(
              color: dark ? MatchColors.nightCard : MatchColors.pink,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
    return SizedBox(
      height: 140,
      child: Center(
        child: SizedBox(
          width: 270,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 60,
                top: 22,
                child: Transform.rotate(
                  angle: -0.22,
                  child: card(Icons.school_outlined, front: false),
                ),
              ),
              Positioned(
                right: 60,
                top: 7,
                child: Transform.rotate(
                  angle: 0.16,
                  child: card(Icons.favorite_rounded, front: true),
                ),
              ),
              Positioned(
                left: 15,
                top: 40,
                child: Icon(
                  Icons.auto_awesome,
                  size: 21,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Positioned(
                right: 8,
                bottom: 22,
                child: Icon(
                  Icons.favorite,
                  size: 22,
                  color: (dark ? MatchColors.luminous : MatchColors.rose)
                      .withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MatchHomeWelcome extends StatelessWidget {
  const MatchHomeWelcome({
    super.key,
    required this.firstName,
    required this.onDiscover,
    required this.onEdit,
  });
  final String firstName;
  final VoidCallback onDiscover, onEdit;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final introduction = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personas reales.\nConexiones que cuentan.',
          style: theme.textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        Text(
          'Tu próxima conexión puede estar más cerca de lo que imaginas',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 18),
        GradientAction(
          text: 'Descubrir personas',
          icon: Icons.favorite_rounded,
          onPressed: onDiscover,
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hola, $firstName ♡',
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.colorScheme.outlineVariant),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: MatchColors.hero(dark),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, box) => box.maxWidth >= 585
                ? Row(
                    children: [
                      Expanded(child: introduction),
                      const SizedBox(width: 244, child: CampusCards()),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [const CampusCards(), introduction],
                  ),
          ),
        ),
        const SizedBox(height: 14),
        ProfileSection(
          title: 'A tu manera',
          icon: Icons.person_outline,
          child: Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Sé tú. Conecta con quien va contigo.'),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar mi perfil'),
              ),
            ],
          ),
        ),
      ],
    );
  }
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
