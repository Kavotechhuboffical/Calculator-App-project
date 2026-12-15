import 'package:flutter/material.dart';

/// One round, tappable key. Fills its whole grid cell so it is easy to hit.
class CalcKey extends StatelessWidget {
  const CalcKey({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.label,
  });

  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: label != null,
      child: InkResponse(
        onTap: onTap,
        onLongPress: onLongPress,
        radius: 40,
        highlightShape: BoxShape.circle,
        splashColor: const Color(0x22FFFFFF),
        highlightColor: Colors.transparent,
        child: SizedBox.expand(child: Center(child: child)),
      ),
    );
  }
}
