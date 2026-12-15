import 'dart:math' as math;

/// Thrown when an expression cannot be calculated. [message] is safe to show
/// to the person using the app.
class CalcException implements Exception {
  const CalcException(this.message);
  final String message;

  @override
  String toString() => message;
}

enum _T { num, op, lp, rp, fn, constant }

class _Tok {
  const _Tok(this.type, this.text, [this.value = 0]);
  final _T type;
  final String text;
  final double value;
}

/// Reads and calculates expressions such as `2+3×4`, `200+10%`, `sin(30)`.
/// Pure Dart, no Flutter, so it is easy to test.
class CalcEngine {
  CalcEngine._();

  static const String invalid = 'Invalid format';
  static const String div0 = "Can't divide by 0";
  static const String mathError = 'Math error';

  /// Keys that insert a function name and an opening bracket.
  static const List<String> functionKeys = [
    'sin(',
    'cos(',
    'tan(',
    'ln(',
    'log(',
    '√(',
  ];

  /// Calculates [source]. Open brackets at the end are closed for you.
  static double evaluate(String source, {bool degrees = true}) {
    final parser = _Parser(_tokenize(source), degrees);
    final v = parser.parse();
    if (v.isNaN || v.isInfinite) throw const CalcException(mathError);
    return clean(v);
  }

  /// Removes floating point noise: 0.1+0.2 becomes 0.3.
  static double clean(double v) {
    if (v == 0) return 0;
    return double.parse(v.toStringAsPrecision(12));
  }

  /// Turns a number into text. With [group] it adds thousands separators.
  static String format(double v, {bool group = true}) {
    if (v == 0 || v.isNaN || v.isInfinite) return '0';
    final abs = v.abs();
    if (abs >= 1e15 || abs < 1e-9) {
      final s = v.toStringAsExponential(9);
      final i = s.indexOf('e');
      var m = s.substring(0, i);
      final ex = s.substring(i + 1);
      if (m.contains('.')) {
        m = m.replaceFirst(RegExp(r'0+$'), '');
        if (m.endsWith('.')) m = m.substring(0, m.length - 1);
      }
      final sign = ex.startsWith('-') ? '−' : '';
      final digits = ex.replaceFirst(RegExp(r'^[+-]'), '');
      return '${m}E$sign$digits';
    }
    final mag = (math.log(abs) / math.ln10).floor();
    final decimals = math.min(20, math.max(0, 11 - mag));
    var s = v.toStringAsFixed(decimals);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '');
      if (s.endsWith('.')) s = s.substring(0, s.length - 1);
    }
    final neg = s.startsWith('-');
    if (neg) s = s.substring(1);
    final parts = s.split('.');
    final ip = group ? _group(parts[0]) : parts[0];
    final frac = parts.length > 1 ? '.${parts[1]}' : '';
    return '${neg ? '−' : ''}$ip$frac';
  }

  /// Adds thousands separators to every number in an expression, for display.
  static String pretty(String expr) {
    return expr.replaceAllMapped(RegExp(r'\d+(?:\.\d*)?'), (m) {
      final t = m.group(0)!;
      final dot = t.indexOf('.');
      if (dot < 0) return _group(t);
      return _group(t.substring(0, dot)) + t.substring(dot);
    });
  }

  static String _group(String digits) {
    return digits.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  }

  static bool _isDigit(String c) {
    final u = c.codeUnitAt(0);
    return u >= 48 && u <= 57;
  }

  static bool _isLower(String c) {
    final u = c.codeUnitAt(0);
    return u >= 97 && u <= 122;
  }

  static List<_Tok> _tokenize(String src) {
    final out = <_Tok>[];
    var i = 0;
    while (i < src.length) {
      final c = src[i];
      if (c == ' ' || c == ',') {
        i++;
        continue;
      }
      if (_isDigit(c) || c == '.') {
        var j = i;
        while (j < src.length && (_isDigit(src[j]) || src[j] == '.')) {
          j++;
        }
        if (j < src.length && src[j] == 'E') {
          var k = j + 1;
          if (k < src.length &&
              (src[k] == '−' || src[k] == '-' || src[k] == '+')) {
            k++;
          }
          if (k < src.length && _isDigit(src[k])) {
            while (k < src.length && _isDigit(src[k])) {
              k++;
            }
            j = k;
          }
        }
        final text = src.substring(i, j).replaceAll('−', '-');
        final v = double.tryParse(text);
        if (v == null) throw const CalcException(invalid);
        out.add(_Tok(_T.num, text, v));
        i = j;
        continue;
      }
      if (_isLower(c)) {
        var j = i;
        while (j < src.length && _isLower(src[j])) {
          j++;
        }
        final w = src.substring(i, j);
        if (w == 'e') {
          out.add(const _Tok(_T.constant, 'e'));
        } else if (w == 'sin' ||
            w == 'cos' ||
            w == 'tan' ||
            w == 'ln' ||
            w == 'log') {
          out.add(_Tok(_T.fn, w));
        } else {
          throw const CalcException(invalid);
        }
        i = j;
        continue;
      }
      switch (c) {
        case 'π':
          out.add(const _Tok(_T.constant, 'π'));
          break;
        case '√':
          out.add(const _Tok(_T.fn, 'sqrt'));
          break;
        case '(':
          out.add(const _Tok(_T.lp, '('));
          break;
        case ')':
          out.add(const _Tok(_T.rp, ')'));
          break;
        case '+':
          out.add(const _Tok(_T.op, '+'));
          break;
        case '−':
        case '-':
          out.add(const _Tok(_T.op, '−'));
          break;
        case '×':
        case '*':
          out.add(const _Tok(_T.op, '×'));
          break;
        case '÷':
        case '/':
          out.add(const _Tok(_T.op, '÷'));
          break;
        case '^':
        case '%':
        case '!':
          out.add(_Tok(_T.op, c));
          break;
        default:
          throw const CalcException(invalid);
      }
      i++;
    }
    return out;
  }
}

class _Parser {
  _Parser(this.t, this.deg);

  final List<_Tok> t;
  final bool deg;
  int p = 0;
  bool _pct = false; // the factor just read ended with %
  bool _termPct = false; // the term just read was only a percent

  _Tok? get _cur => p < t.length ? t[p] : null;

  bool _isOp(String s) {
    final c = _cur;
    return c != null && c.type == _T.op && c.text == s;
  }

  double parse() {
    if (t.isEmpty) throw const CalcException(CalcEngine.invalid);
    final v = _expr();
    if (p < t.length) throw const CalcException(CalcEngine.invalid);
    return v;
  }

  double _expr() {
    var left = _term();
    while (_isOp('+') || _isOp('−')) {
      final plus = _isOp('+');
      p++;
      var right = _term();
      // 200+10% means 200 plus 10 percent of 200.
      if (_termPct) right = left * right;
      left = plus ? left + right : left - right;
    }
    _termPct = false;
    return left;
  }

  bool _startsFactor() {
    final c = _cur;
    if (c == null) return false;
    return c.type == _T.num ||
        c.type == _T.lp ||
        c.type == _T.fn ||
        c.type == _T.constant;
  }

  double _term() {
    var v = _unary();
    var pctOnly = _pct;
    while (true) {
      if (_isOp('×')) {
        p++;
        v *= _unary();
        pctOnly = false;
      } else if (_isOp('÷')) {
        p++;
        final d = _unary();
        if (d == 0) throw const CalcException(CalcEngine.div0);
        v /= d;
        pctOnly = false;
      } else if (_startsFactor()) {
        v *= _unary(); // 2(3) and 2π
        pctOnly = false;
      } else {
        break;
      }
    }
    _termPct = pctOnly;
    return v;
  }

  double _unary() {
    if (_isOp('−')) {
      p++;
      return -_unary();
    }
    if (_isOp('+')) {
      p++;
      return _unary();
    }
    return _power();
  }

  double _power() {
    final base = _postfix();
    if (_isOp('^')) {
      p++;
      final ex = _unary();
      final v = math.pow(base, ex).toDouble();
      if (v.isNaN || v.isInfinite) throw const CalcException(CalcEngine.mathError);
      _pct = false;
      return v;
    }
    return base;
  }

  double _postfix() {
    var v = _primary();
    _pct = false;
    while (true) {
      if (_isOp('%')) {
        p++;
        v = v / 100;
        _pct = true;
      } else if (_isOp('!')) {
        p++;
        v = _fact(v);
        _pct = false;
      } else {
        break;
      }
    }
    return v;
  }

  double _primary() {
    final c = _cur;
    if (c == null) throw const CalcException(CalcEngine.invalid);
    switch (c.type) {
      case _T.num:
        p++;
        return c.value;
      case _T.constant:
        p++;
        return c.text == 'π' ? math.pi : math.e;
      case _T.lp:
        p++;
        final inner = _expr();
        final after = _cur;
        if (after != null) {
          if (after.type != _T.rp) {
            throw const CalcException(CalcEngine.invalid);
          }
          p++;
        }
        return inner;
      case _T.fn:
        p++;
        final next = _cur;
        double arg;
        if (next != null && next.type == _T.lp) {
          arg = _primary();
        } else if (c.text == 'sqrt') {
          arg = _postfix();
        } else {
          throw const CalcException(CalcEngine.invalid);
        }
        return _apply(c.text, arg);
      case _T.op:
      case _T.rp:
        throw const CalcException(CalcEngine.invalid);
    }
  }

  double _apply(String name, double x) {
    switch (name) {
      case 'sin':
      case 'cos':
      case 'tan':
        return _trig(name, x);
      case 'ln':
        if (x <= 0) throw const CalcException(CalcEngine.mathError);
        return math.log(x);
      case 'log':
        if (x <= 0) throw const CalcException(CalcEngine.mathError);
        return math.log(x) / math.ln10;
      default:
        if (x < 0) throw const CalcException(CalcEngine.mathError);
        return math.sqrt(x);
    }
  }

  double _trig(String name, double x) {
    if (deg && name == 'tan' && x % 180 == 90) {
      throw const CalcException(CalcEngine.mathError);
    }
    final r = deg ? x * math.pi / 180 : x;
    double v;
    if (name == 'sin') {
      v = math.sin(r);
    } else if (name == 'cos') {
      v = math.cos(r);
    } else {
      v = math.tan(r);
    }
    if (v.abs() < 1e-12) return 0;
    if (v.abs() > 1e12) throw const CalcException(CalcEngine.mathError);
    return v;
  }

  double _fact(double v) {
    if (v < 0 || v != v.floorToDouble() || v > 170) {
      throw const CalcException(CalcEngine.mathError);
    }
    var r = 1.0;
    for (var i = 2; i <= v.toInt(); i++) {
      r *= i;
    }
    return r;
  }
}
