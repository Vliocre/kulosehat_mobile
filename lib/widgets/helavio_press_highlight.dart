import 'package:flutter/material.dart';

/// Menu feedback like the reference video: a full-row highlight stays visible
/// while held. A long hold consumes the tap; normal taps still open the option.
class HelavioPressHighlight extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const HelavioPressHighlight({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  State<HelavioPressHighlight> createState() => _HelavioPressHighlightState();
}

class _HelavioPressHighlightState extends State<HelavioPressHighlight> {
  bool _pressed = false;
  void _press(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _press(true),
      onTapUp: (_) => _press(false),
      onTapCancel: () => _press(false),
      onTap: widget.onTap,
      onLongPressStart: (_) => _press(true),
      onLongPressEnd: (_) => _press(false),
      onLongPressCancel: () => _press(false),
      onLongPressMoveUpdate: (details) {
        final size = context.size;
        if (size != null) {
          _press((Offset.zero & size).contains(details.localPosition));
        }
      },
      child: AnimatedContainer(
        key: ValueKey('pressed-${widget.label}'),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        color: _pressed ? const Color(0x200F6055) : Colors.transparent,
        child: const SizedBox.expand(),
      ),
    ),
  );
}
