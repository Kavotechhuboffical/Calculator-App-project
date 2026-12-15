import 'package:flutter/material.dart';

import '../theme.dart';

/// Bottom sheet with an animated finger typing a PIN on a small keypad.
Future<void> showPinTutorial(BuildContext context, String message) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: CalcColors.panel,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _Demo(),
          const SizedBox(height: 20),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, color: CalcColors.digit)),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CalcColors.blue,
              foregroundColor: CalcColors.display,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('GOT IT'),
          ),
        ]),
      ),
    ),
  );
}

class _Demo extends StatefulWidget {
  const _Demo();
  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> with SingleTickerProviderStateMixin {
  static const keys = [
    'AC', '%', '()', '÷', //
    '7', '8', '9', '×',
    '4', '5', '6', '−',
    '1', '2', '3', '+',
    '0', '.', '⌫', '=',
  ];
  static const taps = ['1', '2', '3', '4', '='];
  static const w = 52.0, h = 36.0;

  late final AnimationController anim =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..repeat();

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (context, _) {
        final step = (anim.value * 6).floor().clamp(0, 5).toInt();
        final tap = taps[step > 4 ? 4 : step];
        final at = keys.indexOf(tap);
        final typed = '1234'.substring(0, step > 3 ? 4 : step + 1);
        return Container(
          width: w * 4 + 16,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: CalcColors.display,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 52,
              width: double.infinity,
              child: Text(typed,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontSize: 32,
                      letterSpacing: 6,
                      color: CalcColors.digit)),
            ),
            SizedBox(
              width: w * 4,
              height: h * 5,
              child: Stack(clipBehavior: Clip.none, children: [
                for (var i = 0; i < keys.length; i++)
                  Positioned(
                    left: (i % 4) * w,
                    top: (i ~/ 4) * h,
                    width: w,
                    height: h,
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: keys[i] == '=' || i == at
                            ? CalcColors.blue
                            : CalcColors.panel,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(keys[i],
                          style: const TextStyle(color: CalcColors.digit)),
                    ),
                  ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 400),
                  left: (at % 4) * w + 18,
                  top: (at ~/ 4) * h + 18,
                  child: const Text('👆', style: TextStyle(fontSize: 34)),
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
