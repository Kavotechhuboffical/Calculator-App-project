import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calc_controller.dart';
import '../calc_engine.dart';
import '../theme.dart';
import '../widgets/calc_key.dart';
import '../widgets/pin_tutorial.dart';
import '../widgets/welcome.dart';
import 'converter_screen.dart';
import 'vault_screen.dart';

/// The calculator, laid out like the reference screenshot: dark display on
/// top, a drag handle, then a grey keypad with a tall blue = key.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final CalcController c = CalcController();
  bool needsPin = false; // true until the first PIN is saved
  String? firstPin;

  static const _setText = 'Set your PIN and press the = button';
  static const _repeatText = 'Repeat the PIN and press = to confirm';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (await Vault.exists() || !mounted) return;
      setState(() => needsPin = true);
      await showWelcome(context);
      if (!mounted) return;
      await showPinTutorial(context, _setText);
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _setup(String pin) async {
    c.clear();
    if (firstPin == null) {
      setState(() => firstPin = pin);
      await showPinTutorial(context, _repeatText);
    } else if (firstPin == pin) {
      await Vault.create(pin);
      if (!mounted) return;
      setState(() => needsPin = false);
      _say('PIN saved. Type it and press = to open your vault.');
    } else {
      setState(() => firstPin = null);
      _say('PINs did not match. Set it again.');
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _press(String key) async {
    if (key == '=' && needsPin && RegExp(r'^\d{4,8}$').hasMatch(c.expr)) {
      HapticFeedback.selectionClick();
      await _setup(c.expr);
      return;
    }
    if (key == '=' && await Vault.check(c.expr)) {
      c.clear();
      if (mounted) openVault(context);
      return;
    }
    HapticFeedback.selectionClick();
    c.input(key);
  }

  double _exprSize(int n) {
    if (n <= 9) return 56;
    if (n <= 11) return 46;
    if (n <= 14) return 38;
    if (n <= 17) return 32;
    return 26;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CalcColors.display,
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final mq = MediaQuery.of(context);
          final bottom = mq.viewPadding.bottom;
          final rowH = ((mq.size.height - bottom) * 0.52 / 5)
              .clamp(54.0, 84.0)
              .toDouble();
          return Column(
            children: [
              Expanded(child: _display(context, mq.padding.top)),
              _handle(),
              _panel(rowH, bottom),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------- display

  Widget _display(BuildContext context, double topInset) {
    final text = CalcEngine.pretty(c.expr);
    final hasError = c.error != null;
    final line = hasError ? c.error! : (c.preview ?? '');
    return Stack(
      children: [
        if (needsPin && c.expr.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(firstPin == null ? _setText : _repeatText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 18, color: CalcColors.preview)),
            ),
          ),
        Positioned(
          top: topInset + 8,
          right: 6.5,
          child: Row(
            children: [
              if (c.scientific)
                SizedBox(
                  width: 56,
                  height: 44,
                  child: InkResponse(
                    onTap: c.toggleDegrees,
                    radius: 24,
                    child: Center(
                      child: Text(
                        c.degrees ? 'DEG' : 'RAD',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: CalcColors.blue,
                        ),
                      ),
                    ),
                  ),
                ),
              _topIcon(
                label: 'Scientific keys',
                onTap: c.toggleScientific,
                child: Text(
                  '√x',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w400,
                    color: c.scientific ? CalcColors.blue : Colors.white,
                  ),
                ),
              ),
              _topIcon(
                label: 'Converter',
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ConverterScreen())),
                child: const Icon(Icons.currency_exchange,
                    size: 26, color: Colors.white),
              ),
            ],
          ),
        ),
        Positioned.fill(
          top: topInset + 64,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    reverse: true,
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        text,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: _exprSize(text.length),
                          fontWeight: FontWeight.w300,
                          color: CalcColors.expression,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 44,
                  width: double.infinity,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: hasError ? 22 : 34,
                        fontWeight: FontWeight.w300,
                        color: hasError ? CalcColors.error : CalcColors.preview,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _topIcon({
    required Widget child,
    required VoidCallback onTap,
    required String label,
  }) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: Center(child: child),
        ),
      ),
    );
  }

  // ----------------------------------------------------------------- handle

  Widget _handle() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: c.toggleScientific,
      onVerticalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -200) {
          c.setScientific(true);
        } else if (v > 200) {
          c.setScientific(false);
        }
      },
      child: Container(
        height: 20,
        color: CalcColors.display,
        alignment: const Alignment(0, 0.25),
        child: Container(
          width: 30,
          height: 3,
          decoration: BoxDecoration(
            color: CalcColors.handle,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ panel

  Widget _panel(double rowH, double bottomInset) {
    return Material(
      color: CalcColors.panel,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: c.scientific
                  ? _sciPad(rowH)
                  : const SizedBox(width: double.infinity),
            ),
            SizedBox(
              height: rowH * 5,
              child: LayoutBuilder(
                builder: (context, box) => _mainPad(rowH, box.maxWidth / 4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sciPad(double rowH) {
    const rows = [
      ['sin(', 'cos(', 'tan(', '√('],
      ['ln(', 'log(', '^', '!'],
      ['(', ')', 'π', 'e'],
    ];
    const names = {
      'sin(': 'sin',
      'cos(': 'cos',
      'tan(': 'tan',
      '√(': '√',
      'ln(': 'ln',
      'log(': 'log',
    };
    return Column(
      children: [
        for (final r in rows)
          SizedBox(
            height: rowH * 0.72,
            child: Row(
              children: [
                for (final k in r)
                  Expanded(
                    child: CalcKey(
                      label: names[k] ?? k,
                      onTap: () => _press(k),
                      child: Text(
                        names[k] ?? k,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w400,
                          color: CalcColors.blue,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _num(String t) {
    return CalcKey(
      onTap: () => _press(t),
      child: Text(
        t,
        style: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w300,
          color: CalcColors.digit,
        ),
      ),
    );
  }

  Widget _blue(String glyph, String key, String label, {double size = 38}) {
    return CalcKey(
      label: label,
      onTap: () => _press(key),
      child: Text(
        glyph,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w400,
          color: CalcColors.blue,
        ),
      ),
    );
  }

  Widget _row(List<Widget> cells) {
    return Expanded(
      child: Row(
        children: [for (final w in cells) Expanded(child: w)],
      ),
    );
  }

  Widget _mainPad(double rowH, double colW) {
    const gap = SizedBox.shrink();
    return Stack(
      children: [
        Column(
          children: [
            _row([
              _blue('C', 'C', 'Clear'),
              _blue('÷', '÷', 'Divide'),
              _blue('×', '×', 'Multiply'),
              CalcKey(
                label: 'Delete',
                onTap: () => _press('DEL'),
                onLongPress: () {
                  HapticFeedback.mediumImpact();
                  c.clear();
                },
                child: const Icon(Icons.backspace_outlined,
                    size: 30, color: CalcColors.blue),
              ),
            ]),
            _row([_num('7'), _num('8'), _num('9'), _blue('−', '−', 'Minus')]),
            _row([_num('4'), _num('5'), _num('6'), _blue('+', '+', 'Plus')]),
            _row([_num('1'), _num('2'), _num('3'), gap]),
            _row([
              CalcKey(
                label: 'Percent',
                onTap: () => _press('%'),
                child: const Text(
                  '%',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                    color: CalcColors.digit,
                  ),
                ),
              ),
              _num('0'),
              _num('.'),
              gap,
            ]),
          ],
        ),
        Positioned(
          right: 0,
          top: rowH * 3,
          width: colW,
          height: rowH * 2,
          child: Center(
            child: SizedBox(
              width: colW * 0.64,
              height: rowH * 1.6,
              child: Semantics(
                button: true,
                label: 'Equals',
                excludeSemantics: true,
                child: Material(
                  color: CalcColors.blue,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _press('='),
                    onLongPress: () {
                      if (!needsPin) openVaultDoor(context);
                    },
                    child: const Center(
                      child: Text(
                        '=',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w300,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
