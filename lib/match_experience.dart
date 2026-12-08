import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'backend.dart';
import 'sprint2_components.dart';

Future<bool> showMatchExperience(BuildContext context, String matchId) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => MatchCelebration(
        selfPortrait: MatchPortrait(matchId: matchId, side: 'self'),
        otherPortrait: MatchPortrait(matchId: matchId, side: 'other'),
        onContinue: () => Navigator.pop(ctx, false),
        onChat: () => Navigator.pop(ctx, true),
      ),
    ) ??
    false;

class MatchPortrait extends StatefulWidget {
  const MatchPortrait({super.key, required this.matchId, required this.side});
  final String matchId, side;
  @override
  State<MatchPortrait> createState() => _MatchPortraitState();
}

class _MatchPortraitState extends State<MatchPortrait> {
  late Future<Uint8List> image = load();

  @override
  void didUpdateWidget(covariant MatchPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId || oldWidget.side != widget.side) {
      image = load();
    }
  }

  Future<Uint8List> load() => Backend.image('/social/match/photo', {
    'matchId': widget.matchId,
    'side': widget.side,
  });
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: image,
    builder: (_, s) => s.hasData
        ? Image.memory(
            s.data!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(
              Icons.person_outline_rounded,
              size: 42,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        : s.hasError
        ? Icon(
            Icons.person_outline_rounded,
            size: 42,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          )
        : const Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
  );
}
