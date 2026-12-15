import 'package:flutter/material.dart';

import '../calc_controller.dart';
import '../calc_engine.dart';
import '../theme.dart';

/// A small converter: amount times the rate you type. No rates are built in,
/// so it works for any currency or unit.
Future<void> showConverterSheet(BuildContext context, CalcController calc) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: CalcColors.panel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ConverterBody(calc: calc),
  );
}

class _ConverterBody extends StatefulWidget {
  const _ConverterBody({required this.calc});
  final CalcController calc;

  @override
  State<_ConverterBody> createState() => _ConverterBodyState();
}

class _ConverterBodyState extends State<_ConverterBody> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _rate = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _rate.dispose();
    super.dispose();
  }

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', ''));

  double? get _result {
    final a = _num(_amount);
    final r = _num(_rate);
    if (a == null || r == null) return null;
    final v = a * r;
    if (v.isNaN || v.isInfinite) return null;
    return CalcEngine.clean(v);
  }

  void _invertRate() {
    final r = _num(_rate);
    if (r == null || r == 0) return;
    setState(() => _rate.text = CalcEngine.format(CalcEngine.clean(1 / r), group: false));
  }

  InputDecoration _deco(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: CalcColors.preview),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: CalcColors.handle),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: CalcColors.blue, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    final result = _result;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 22, 24, 24 + keyboard),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Converter',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: CalcColors.digit),
          ),
          const SizedBox(height: 6),
          const Text(
            'Type an amount and the rate you want to use. The rate is what one unit is worth.',
            style: TextStyle(fontSize: 14, color: CalcColors.preview, height: 1.4),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amount,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 20, color: CalcColors.digit),
            decoration: _deco('Amount'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _rate,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 20, color: CalcColors.digit),
            decoration: _deco('Rate'),
          ),
          const SizedBox(height: 18),
          Text(
            result == null ? 'Result' : CalcEngine.format(result),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w300,
              color: result == null ? CalcColors.preview : CalcColors.digit,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: CalcColors.blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: result == null
                      ? null
                      : () {
                          widget.calc
                              .useValue(CalcEngine.format(result, group: false));
                          Navigator.of(context).pop();
                        },
                  child: const Text('Use in calculator'),
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: _invertRate,
                child: const Text('Flip rate',
                    style: TextStyle(color: CalcColors.blue)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
