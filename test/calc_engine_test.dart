import 'package:flutter_test/flutter_test.dart';
import 'package:getcalc/calc_engine.dart';

double ev(String s, {bool degrees = true}) =>
    CalcEngine.evaluate(s, degrees: degrees);

void main() {
  test('basic maths and order', () {
    expect(ev('1+12'), 13);
    expect(ev('2+3×4'), 14);
    expect(ev('(2+3)×4'), 20);
    expect(ev('10÷4'), 2.5);
    expect(ev('−5+2'), -3);
    expect(ev('2×−3'), -6);
  });

  test('floating point noise is removed', () {
    expect(CalcEngine.format(ev('0.1+0.2')), '0.3');
    expect(CalcEngine.format(ev('1÷3')), '0.333333333333');
  });

  test('divide by zero', () {
    expect(
      () => ev('10÷0'),
      throwsA(isA<CalcException>()
          .having((e) => e.message, 'message', "Can't divide by 0")),
    );
  });

  test('percent', () {
    expect(ev('50%'), 0.5);
    expect(ev('200+10%'), 220);
    expect(ev('200−10%'), 180);
    expect(ev('200×10%'), 20);
  });

  test('powers, roots, factorial', () {
    expect(ev('2^3^2'), 512);
    expect(ev('−2^2'), -4);
    expect(ev('√(81)'), 9);
    expect(ev('√9+1'), 4);
    expect(ev('5!'), 120);
  });

  test('functions', () {
    expect(ev('sin(30)'), 0.5);
    expect(ev('cos(90)'), 0);
    expect(ev('tan(45)'), 1);
    expect(ev('ln(e)'), 1);
    expect(ev('log(1000)'), 3);
    expect(ev('sin(30)', degrees: false), closeTo(-0.988031624093, 1e-9));
  });

  test('constants, implicit multiply and open brackets', () {
    expect(ev('2π'), closeTo(6.28318530718, 1e-9));
    expect(ev('2(3+4)'), 14);
    expect(ev('(2+3'), 5);
  });

  test('bad input', () {
    expect(() => ev('2++'), throwsA(isA<CalcException>()));
    expect(() => ev(')'), throwsA(isA<CalcException>()));
    expect(() => ev('√(−4)'), throwsA(isA<CalcException>()));
  });

  test('format', () {
    expect(CalcEngine.format(1234567), '1,234,567');
    expect(CalcEngine.format(1234567, group: false), '1234567');
    expect(CalcEngine.format(-1234.5), '−1,234.5');
    expect(CalcEngine.format(1e20), '1E20');
    expect(CalcEngine.format(1.5e-10), '1.5E−10');
    expect(CalcEngine.format(0), '0');
  });

  test('pretty adds separators to numbers in an expression', () {
    expect(CalcEngine.pretty('1234+5678.5'), '1,234+5,678.5');
    expect(CalcEngine.pretty('12+3'), '12+3');
  });
}
