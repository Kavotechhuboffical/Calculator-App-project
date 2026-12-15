import 'package:flutter/foundation.dart';

import 'calc_engine.dart';

/// Holds what is typed and works out the live answer. No widgets in here.
class CalcController extends ChangeNotifier {
  String expr = '';
  String? preview;
  String? error;
  bool degrees = true;
  bool scientific = false;
  bool _fresh = false; // true right after = was pressed

  static const int maxLength = 60;
  static const String _binary = '+−×÷^';
  static const String _valueEnd = ')%!πe';
  static final RegExp _plain = RegExp(r'^−?[\d.]+(E−?\d+)?$');

  bool _isDigitChar(String c) {
    final u = c.codeUnitAt(0);
    return u >= 48 && u <= 57;
  }

  bool _endsValue() {
    if (expr.isEmpty) return false;
    final last = expr[expr.length - 1];
    return _isDigitChar(last) || _valueEnd.contains(last);
  }

  String _trailingNumber() {
    final m = RegExp(r'(\d*\.?\d*)$').firstMatch(expr);
    return m?.group(1) ?? '';
  }

  String _prepared(String s) {
    var r = s;
    while (r.isNotEmpty && _binary.contains(r[r.length - 1])) {
      r = r.substring(0, r.length - 1);
    }
    return r;
  }

  /// One key press. Keys: 0-9 . + − × ÷ ^ % ! ( ) π e, sin( cos( tan( ln(
  /// log( √(, and the actions C, DEL and =.
  void input(String key) {
    if (key == 'C') {
      clear();
      return;
    }
    if (key == '=') {
      equals();
      return;
    }
    if (key == 'DEL') {
      backspace();
      return;
    }
    error = null;
    if (expr.length >= maxLength && !_fresh) {
      notifyListeners();
      return;
    }
    if (key.length == 1 && _isDigitChar(key)) {
      _digit(key);
    } else if (key == '.') {
      _dot();
    } else if (key.length == 1 && _binary.contains(key)) {
      _operator(key);
    } else if (key == '%' || key == '!') {
      _postfix(key);
    } else if (key == ')') {
      _close();
    } else {
      _open(key); // ( π e and the function keys
    }
    _fresh = false;
    _refresh();
    notifyListeners();
  }

  void _digit(String d) {
    if (_fresh) {
      expr = d;
      return;
    }
    if (_endsValue() && !_isDigitChar(expr[expr.length - 1])) expr += '×';
    final tn = _trailingNumber();
    if (tn.replaceAll('.', '').length >= 15) return;
    if (tn == '0') {
      expr = expr.substring(0, expr.length - 1) + d;
      return;
    }
    expr += d;
  }

  void _dot() {
    if (_fresh || expr.isEmpty) {
      expr = '0.';
      return;
    }
    final last = expr[expr.length - 1];
    if (last == '.') return;
    if (_isDigitChar(last)) {
      if (_trailingNumber().contains('.')) return;
      expr += '.';
    } else if (_valueEnd.contains(last)) {
      expr += '×0.';
    } else {
      expr += '0.';
    }
  }

  void _operator(String op) {
    if (expr.isEmpty) {
      if (op == '−') expr = '−';
      return;
    }
    final last = expr[expr.length - 1];
    if (last == '(') {
      if (op == '−') expr += op;
      return;
    }
    if (!_binary.contains(last)) {
      expr += op;
      return;
    }
    if (op == '−' && (last == '×' || last == '÷' || last == '^')) {
      expr += op;
      return;
    }
    var s = expr;
    while (s.isNotEmpty && _binary.contains(s[s.length - 1])) {
      s = s.substring(0, s.length - 1);
    }
    if (s.isEmpty || s.endsWith('(')) {
      expr = op == '−' ? s + op : s;
      return;
    }
    expr = s + op;
  }

  void _postfix(String key) {
    if (!_endsValue()) return;
    expr += key;
  }

  void _open(String key) {
    if (_fresh) {
      expr = key;
      return;
    }
    if (_endsValue()) expr += '×';
    expr += key;
  }

  void _close() {
    final open = '('.allMatches(expr).length;
    final close = ')'.allMatches(expr).length;
    if (open > close && _endsValue()) expr += ')';
  }

  void _refresh() {
    preview = null;
    final src = _prepared(expr);
    if (src.isEmpty || _plain.hasMatch(src)) return;
    try {
      preview = CalcEngine.format(CalcEngine.evaluate(src, degrees: degrees));
    } on CalcException {
      preview = null;
    }
  }

  void equals() {
    final src = _prepared(expr);
    if (src.isEmpty) return;
    try {
      final v = CalcEngine.evaluate(src, degrees: degrees);
      expr = CalcEngine.format(v, group: false);
      preview = null;
      error = null;
      _fresh = true;
    } on CalcException catch (e) {
      error = e.message;
      preview = null;
    }
    notifyListeners();
  }

  void backspace() {
    error = null;
    _fresh = false;
    if (expr.isNotEmpty) {
      var cut = 1;
      for (final f in CalcEngine.functionKeys) {
        if (expr.endsWith(f)) {
          cut = f.length;
          break;
        }
      }
      expr = expr.substring(0, expr.length - cut);
    }
    _refresh();
    notifyListeners();
  }

  void clear() {
    expr = '';
    preview = null;
    error = null;
    _fresh = false;
    notifyListeners();
  }

  void toggleScientific() => setScientific(!scientific);

  void setScientific(bool on) {
    if (scientific == on) return;
    scientific = on;
    notifyListeners();
  }

  void toggleDegrees() {
    degrees = !degrees;
    _refresh();
    notifyListeners();
  }

  /// Puts a finished number (from the converter) into the calculator.
  void useValue(String raw) {
    expr = raw;
    preview = null;
    error = null;
    _fresh = true;
    notifyListeners();
  }
}
