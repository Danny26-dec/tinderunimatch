import 'package:flutter/material.dart';

/// All actions use the same server-authorized vote callback as the buttons.
class DiscoverySwipe extends StatefulWidget {
  const DiscoverySwipe({
    super.key,
    required this.child,
    required this.onVote,
    this.enabled = true,
  });
  final Widget child;
  final Future<void> Function(String) onVote;
  final bool enabled;
  @override
  State<DiscoverySwipe> createState() => _DiscoverySwipeState();
}

class _DiscoverySwipeState extends State<DiscoverySwipe> {
  double offset = 0;
  bool sending = false, dragging = false;
  Future<void> finish() async {
    if (sending || !widget.enabled) return;
    final kind = offset >= 90
        ? 'match'
        : offset <= -90
        ? 'pass'
        : null;
    if (kind == null) {
      setState(() => offset = 0);
      return;
    }
    setState(() {
      sending = true;
      offset = kind == 'match' ? 220 : -220;
    });
    try {
      await widget.onVote(kind);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se guardó el voto. Reintenta.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          sending = false;
          offset = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label:
          'Tarjeta: desliza a la derecha para MATCH o a la izquierda para PASS',
      child: GestureDetector(
        onHorizontalDragStart: !widget.enabled || sending
            ? null
            : (_) => setState(() => dragging = true),
        onHorizontalDragUpdate: !widget.enabled || sending
            ? null
            : (d) => setState(
                () => offset = (offset + d.delta.dx).clamp(-220, 220),
              ),
        onHorizontalDragCancel: () => setState(() {
          dragging = false;
          offset = 0;
        }),
        onHorizontalDragEnd: !widget.enabled || sending
            ? null
            : (_) {
                setState(() => dragging = false);
                finish();
              },
        child: AnimatedContainer(
          duration: Duration(milliseconds: dragging ? 0 : 180),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(offset, 0, 0)
            ..rotateZ(offset / 2400),
          child: Stack(
            children: [
              widget.child,
              if (offset.abs() > 25)
                Positioned(
                  top: 24,
                  left: offset > 0 ? 20 : null,
                  right: offset < 0 ? 20 : null,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        offset > 0 ? 'MATCH ♡' : 'PASS',
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
