import 'package:flutter_test/flutter_test.dart';
import 'package:getcalc/calc_controller.dart';

CalcController press(List<String> keys) {
  final c = CalcController();
  for (final k in keys) {
    c.input(k);
  }
  return c;
}

void main() {
  test('typing shows a live answer, = keeps the result', () {
    final c = press(['1', '+', '1', '2']);
    expect(c.expr, '1+12');
    expect(c.preview, '13');
    c.input('=');
    expect(c.expr, '13');
    expect(c.preview, isNull);
  });

  test('a digit after = starts a new sum, an operator carries on', () {
    final a = press(['2', '+', '2', '=', '5']);
    expect(a.expr, '5');
    final b = press(['2', '+', '2', '=', '×', '3']);
    expect(b.expr, '4×3');
    expect(b.preview, '12');
  });

  test('clear and delete', () {
    final c = press(['1', '2', 'DEL']);
    expect(c.expr, '1');
    c.input('C');
    expect(c.expr, '');
  });

  test('delete removes a whole function name', () {
    final c = press(['sin(', '3', '0']);
    expect(c.preview, '0.5');
    c.input('DEL');
    c.input('DEL');
    c.input('DEL');
    expect(c.expr, '');
  });

  test('a new operator replaces the last one', () {
    expect(press(['5', '+', '×']).expr, '5×');
    expect(press(['5', '×', '−']).expr, '5×−');
    expect(press(['×', '5']).expr, '5');
  });

  test('zeros and decimals', () {
    expect(press(['0', '0', '7']).expr, '7');
    expect(press(['.', '5']).expr, '0.5');
    expect(press(['1', '.', '2', '.']).expr, '1.2');
  });

  test('percent preview', () {
    final c = press(['5', '0', '%']);
    expect(c.preview, '0.5');
    final d = press(['2', '0', '0', '+', '1', '0', '%']);
    expect(d.preview, '220');
  });

  test('divide by zero shows a friendly message and keeps the sum', () {
    final c = press(['5', '÷', '0', '=']);
    expect(c.error, "Can't divide by 0");
    expect(c.expr, '5÷0');
    c.input('DEL');
    expect(c.error, isNull);
  });

  test('brackets multiply automatically', () {
    expect(press(['2', '(']).expr, '2×(');
    final c = press(['(', '2', '+', '3', ')', '×', '4']);
    expect(c.preview, '20');
  });
}
