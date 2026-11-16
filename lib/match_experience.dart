import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'sprint2_components.dart';

final _claimedMatches = <String>{};
Future<void> _celebrationQueue = Future.value();
Future<bool> showMatchExperience(
  BuildContext context, {
  required String uid,
  required String matchId,
}) async {
  final key = '$uid:$matchId';
  if (!_claimedMatches.add(key)) return false;
  final before = _celebrationQueue;
  final result = before.then((_) async {
    final prefs = await SharedPreferences.getInstance(),
        storageKey = 'matchu.seenMatch.$key';
    if (prefs.getBool(storageKey) == true || !context.mounted) return false;
    final value = await showDialog<bool>(
      context: context,
      builder: (ctx) => MatchCelebration(
        selfPortrait: MatchPortrait(matchId: matchId, side: 'self'),
        otherPortrait: MatchPortrait(matchId: matchId, side: 'other'),
        onContinue: () => Navigator.pop(ctx, false),
        onChat: () => Navigator.pop(ctx, true),
      ),
    );
    await prefs.setBool(storageKey, true);
    return value == true;
  });
  _celebrationQueue = result.then<void>((_) {}).catchError((Object _) {});
  try {
    return await result;
  } catch (_) {
    _claimedMatches.remove(key);
    return false;
  }
}

class MatchPortrait extends StatefulWidget {
  const MatchPortrait({super.key, required this.matchId, required this.side});
  final String matchId, side;
  @override
  State<MatchPortrait> createState() => _MatchPortraitState();
}

class _MatchPortraitState extends State<MatchPortrait> {
  late Future<Uint8List> image = load();
  Future<Uint8List> load() => Backend.image('/social/match/photo', {
    'matchId': widget.matchId,
    'side': widget.side,
  });
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: image,
    builder: (_, s) => s.hasData
        ? Image.memory(s.data!, fit: BoxFit.cover)
        : s.hasError
        ? IconButton(
            onPressed: () => setState(() => image = load()),
            tooltip: 'Reintentar fotografía',
            icon: const Icon(Icons.refresh),
          )
        : const Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
  );
}
