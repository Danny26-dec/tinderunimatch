import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'browser_media_stub.dart'
    if (dart.library.js_interop) 'browser_media_web.dart';

/// The enclosing Scaffold leaves keyboard resizing to this chat layout.
class ChatDock extends StatefulWidget {
  const ChatDock({
    super.key,
    required this.messages,
    this.composer,
    this.viewportBottom,
  });

  final Widget messages;
  final Widget? composer;
  final Stream<double?>? viewportBottom;

  @override
  State<ChatDock> createState() => _ChatDockState();
}

class _ChatDockState extends State<ChatDock> {
  late final viewportBottom = widget.viewportBottom ?? chatViewportBottom();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double?>(
      stream: viewportBottom,
      builder: (context, viewport) {
        final screenHeight = MediaQuery.sizeOf(context).height;
        final keyboard = math.max(
          MediaQuery.viewInsetsOf(context).bottom,
          screenHeight - (viewport.data ?? screenHeight),
        );
        return LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: EdgeInsets.only(
              bottom: keyboard.clamp(0.0, constraints.maxHeight),
            ),
            child: Column(
              children: [
                Expanded(child: widget.messages),
                if (widget.composer case final composer?)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(0, constraints.maxHeight - keyboard),
                    ),
                    child: SingleChildScrollView(
                      reverse: true,
                      primary: false,
                      child: SafeArea(
                        top: false,
                        bottom: keyboard == 0,
                        child: composer,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
