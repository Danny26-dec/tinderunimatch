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
  late final hearts = List.generate(22, (index) {
    final random = math.Random(989 + index * 181);
    return (
      x: random.nextDouble(),
      phase: index == 0 ? .20 : random.nextDouble(),
      speed: .63 + random.nextDouble() * .79,
      size: 11 + random.nextDouble() * 25,
      opacity: .25 + random.nextDouble() * .64,
      drift: 8 + random.nextDouble() * 24,
    );
  });
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      '¡Es un Match!',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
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
                if (!MediaQuery.disableAnimationsOf(context))
                  for (final heart in hearts)
                    Builder(
                      builder: (_) {
                        final step =
                            (heart.phase + controller.value * heart.speed) % 1;
                        final fade = math.sin(math.pi * step);
                        return Positioned(
                          left:
                              heart.x * (c.maxWidth - heart.size) +
                              math.sin(step * math.pi * 2 + heart.phase * 6) *
                                  heart.drift,
                          top: c.maxHeight - step * (c.maxHeight + heart.size),
                          child: ExcludeSemantics(
                            child: Opacity(
                              opacity: (fade * heart.opacity).clamp(0.0, 1.0),
                              child: ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFE51B3E),
                                        Color(0xFFFF668E),
                                      ],
                                    ).createShader(bounds),
                                child: Icon(
                                  Icons.favorite_rounded,
                                  size: heart.size,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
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
                    'Ambos quieren conocerse',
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
        child: const Text('Iniciar conversación'),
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
    duration: const Duration(seconds: 5),
  )..repeat();
  bool? motionAllowed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowed = !MediaQuery.disableAnimationsOf(context);
    if (motionAllowed != allowed) {
      motionAllowed = allowed;
      if (allowed) {
        controller.repeat();
      } else {
        controller
          ..stop()
          ..value = 0;
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final size = math.min(constraints.maxWidth, 210.0);
            final center = size / 2;
            final primary = Theme.of(context).colorScheme.primary;
            return SizedBox.square(
              dimension: size,
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var ring = 0; ring < 3; ring++)
                      Builder(
                        builder: (_) {
                          final pulse =
                              .5 +
                              .5 *
                                  math.sin(
                                    (controller.value - ring * .27) *
                                        math.pi *
                                        2,
                                  );
                          final diameter =
                              size * [.34, .63, .94][ring] + pulse * 3;
                          return Container(
                            width: diameter,
                            height: diameter,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: primary.withValues(
                                  alpha: .22 + pulse * .18,
                                ),
                                width: 1.2,
                              ),
                            ),
                          );
                        },
                      ),
                    Transform.rotate(
                      angle: controller.value * math.pi * 2,
                      child: Container(
                        width: size * .94,
                        height: size * .94,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            colors: [
                              Colors.transparent,
                              Colors.transparent,
                              primary.withValues(alpha: .06),
                              primary.withValues(alpha: .38),
                              Colors.transparent,
                            ],
                            stops: const [0, .67, .78, .96, 1],
                          ),
                        ),
                      ),
                    ),
                    for (var heart = 0; heart < 5; heart++)
                      Builder(
                        builder: (_) {
                          final phase = heart * math.pi * 2 / 5;
                          final drift = controller.value * math.pi * 2 + phase;
                          final bob =
                              .5 +
                              .5 *
                                  math.sin(
                                    controller.value * math.pi * 4 + heart,
                                  );
                          final heartSize = 17 + bob * 3;
                          final radius = size * .29;
                          final x =
                              math.cos(phase) * radius +
                              math.sin(drift) * size * .085;
                          final y =
                              math.sin(phase) * radius +
                              math.sin(drift * .72) * size * .035;
                          return Positioned(
                            left: center - heartSize / 2 + x,
                            top: center - heartSize / 2 + y,
                            child: Icon(
                              Icons.favorite_rounded,
                              size: heartSize,
                              color: primary.withValues(alpha: .8 + bob * .2),
                            ),
                          );
                        },
                      ),
                    Icon(
                      Icons.school_outlined,
                      size: 34,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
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
