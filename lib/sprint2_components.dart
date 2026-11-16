import 'dart:math' as math;

import 'package:flutter/material.dart';

class MatchCelebration extends StatefulWidget {
  const MatchCelebration({
    super.key,
    required this.onChat,
    required this.onContinue,
  });
  final VoidCallback onChat, onContinue;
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
    title: const Text('¡Es un Match!'),
    content: SizedBox(
      width: 360,
      height: 180,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Stack(
          children: [
            for (var n = 0; n < 7; n++)
              Positioned(
                left: 20 + n * 37.0,
                bottom: controller.value * 110 + (n % 3) * 12,
                child: Icon(
                  Icons.favorite_rounded,
                  size: 22 + (n % 3) * 8,
                  color: Theme.of(context).colorScheme.primary,
                ),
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
    actions: [
      TextButton(onPressed: widget.onContinue, child: const Text('Continuar')),
      FilledButton(
        onPressed: widget.onChat,
        child: const Text('Enviar mensaje'),
      ),
    ],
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

String chatDayLabel(DateTime date, DateTime now) {
  final d = date.toLocal(), n = now.toLocal();
  if (d.year == n.year && d.month == n.month && d.day == n.day) return 'Hoy';
  final yesterday = DateTime(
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
