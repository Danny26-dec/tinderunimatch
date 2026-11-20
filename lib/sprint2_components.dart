import 'dart:math' as math;

import 'package:flutter/material.dart';

class MatchCelebration extends StatefulWidget {
  const MatchCelebration({
    super.key,
    required this.onChat,
    required this.onContinue,
    this.selfPortrait,
    this.otherPortrait,
  });
  final VoidCallback onChat, onContinue;
  final Widget? selfPortrait, otherPortrait;
  @override
  State<MatchCelebration> createState() => _MatchCelebrationState();
}

class _MatchCelebrationState extends State<MatchCelebration>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..forward();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('¡Es un Match!', textAlign: TextAlign.center),
    content: SizedBox(
      width: 360,
      height: 240,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => LayoutBuilder(
            builder: (context, c) => Stack(
              alignment: Alignment.center,
              children: [
                for (var n = 0; n < 18; n++)
                  Positioned(
                    left: (n * 53.0) % math.max(1, c.maxWidth - 24),
                    top: ((controller.value + n / 18) % 1) * 270 - 25,
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 14 + (n % 3) * 6,
                      color: Theme.of(context).colorScheme.primary
                          .withValues(alpha: .4),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _portrait(widget.selfPortrait),
                    const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.favorite, size: 28),
                    ),
                    _portrait(widget.otherPortrait),
                  ],
                ),
                const Align(
                  alignment: Alignment.bottomCenter,
                  child: Text(
                    'El interés es mutuo. Comiencen una nueva historia.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: widget.onContinue,
        child: const Text('Seguir descubriendo'),
      ),
      FilledButton(
        onPressed: widget.onChat,
        child: const Text('Enviar mensaje'),
      ),
    ],
  );
  Widget _portrait(Widget? child) => Container(
    width: 86,
    height: 86,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: Theme.of(context).colorScheme.primary,
        width: 3,
      ),
    ),
    child: ClipOval(child: child ?? const Icon(Icons.person_outline, size: 44)),
  );
}

class SearchingStudentsRadar extends StatefulWidget {
  const SearchingStudentsRadar({super.key});
  @override
  State<SearchingStudentsRadar> createState() => _SearchingStudentsRadarState();
}

class _SearchingStudentsRadarState extends State<SearchingStudentsRadar>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        SizedBox(
          width: 210,
          height: 210,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => Stack(
              alignment: Alignment.center,
              children: [
                for (final size in [70.0, 130.0, 200.0])
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary
                            .withValues(alpha: .35),
                      ),
                    ),
                  ),
                Transform.rotate(
                  angle: controller.value * math.pi * 2,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        colors: [
                          Colors.transparent,
                          Theme.of(context).colorScheme.primary
                              .withValues(alpha: .4),
                        ],
                      ),
                    ),
                  ),
                ),
                for (var n = 0; n < 5; n++)
                  Positioned(
                    left:
                        90 +
                        math.cos(controller.value * math.pi * 2 + n * 1.25) *
                            75,
                    top:
                        90 +
                        math.sin(controller.value * math.pi * 2 + n * 1.25) *
                            75,
                    child: Icon(
                      Icons.favorite,
                      size: 22,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                const Icon(Icons.school_outlined, size: 35),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Buscando estudiantes compatibles...',
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class MatchRadar extends StatelessWidget {
  const MatchRadar({
    super.key,
    required this.items,
    required this.onSelect,
    required this.onSearch,
    required this.busy,
  });
  final List<Map<String, dynamic>> items;
  final ValueChanged<int> onSelect;
  final VoidCallback onSearch;
  final bool busy;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        'Radar de afinidades',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      ),
      const Text(
        'Personas compatibles · no representa ubicación GPS',
        textAlign: TextAlign.center,
      ),
      LayoutBuilder(
        builder: (context, box) {
          final size = math.min(box.maxWidth, 340.0),
              colors = Theme.of(context).colorScheme;
          return SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final ratio in [.32, .62, .92])
                  Container(
                    width: size * ratio,
                    height: size * ratio,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.outlineVariant),
                    ),
                  ),
                Icon(Icons.favorite_border, size: 34, color: colors.primary),
                for (var n = 0; n < math.min(items.length, 8); n++)
                  Positioned(
                    left:
                        size / 2 - 24 + math.cos(n * math.pi / 4) * size * .34,
                    top: size / 2 - 24 + math.sin(n * math.pi / 4) * size * .34,
                    child: IconButton.filledTonal(
                      tooltip: 'Ver ${items[n]['firstName'] ?? 'perfil'}',
                      onPressed: busy ? null : () => onSelect(n),
                      icon: const Icon(Icons.favorite_rounded),
                    ),
                  ),
                if (items.isEmpty)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Text(
                      busy ? 'Buscando…' : 'Sin perfiles disponibles',
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      TextButton.icon(
        onPressed: busy ? null : onSearch,
        icon: const Icon(Icons.refresh),
        label: const Text('Buscar nuevamente'),
      ),
    ],
  );
}

DateTime boliviaChatTime(DateTime date) =>
    date.toUtc().subtract(const Duration(hours: 4));

String chatDayLabel(DateTime date, DateTime now) {
  final d = boliviaChatTime(date), n = boliviaChatTime(now);
  if (d.year == n.year && d.month == n.month && d.day == n.day) return 'Hoy';
  final yesterday = DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).subtract(const Duration(days: 1));
  if (d.year == yesterday.year &&
      d.month == yesterday.month &&
      d.day == yesterday.day) {
    return 'Ayer';
  }
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

Future<String?> pickChatEmoji(BuildContext context) => showDialog<String>(
  context: context,
  builder: (ctx) => AlertDialog(
    title: const Text('Emojis'),
    content: SizedBox(
      width: 300,
      height: 210,
      child: GridView.count(
        crossAxisCount: 6,
        children: [
          for (final emoji in [
            '😊',
            '🥰',
            '😍',
            '😂',
            '❤️',
            '💕',
            '😉',
            '🤗',
            '👍',
            '🎉',
            '🎓',
            '📚',
            '✨',
            '🌹',
            '😎',
            '🙌',
            '🤔',
            '😅',
            '👏',
            '💜',
            '👋',
            '☕',
            '🎶',
            '🌟',
          ])
            TextButton(
              onPressed: () => Navigator.pop(ctx, emoji),
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Cerrar'),
      ),
    ],
  ),
);
