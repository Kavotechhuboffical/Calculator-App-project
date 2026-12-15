import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../calc_engine.dart';
import '../theme.dart';
import 'currency_picker.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});
  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  List<String> codes = ['USD', 'GHS', 'NGN'];
  Map<String, num> rates = {};
  String amount = '1';
  String status = 'Loading rates...';
  int active = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<File> _file() async => File(
      '${(await getApplicationDocumentsDirectory()).path}/converter.json');

  Future<void> _start() async {
    try {
      final j = jsonDecode(await (await _file()).readAsString());
      codes = List<String>.from(j['codes']);
      rates = Map<String, num>.from(j['rates']);
      status = j['status'];
      if (mounted) setState(() {});
    } catch (_) {} // first run
    await _fetch();
  }

  Future<void> _save() async => (await _file()).writeAsString(
      jsonEncode({'codes': codes, 'rates': rates, 'status': status}));

  // fawazahmed0/exchange-api: open source (CC0), no key, updated daily.
  static const _sources = [
    'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.min.json',
    'https://latest.currency-api.pages.dev/v1/currencies/usd.min.json',
  ];

  Future<void> _fetch() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    var ok = false;
    for (final url in _sources) {
      try {
        final req = await client.getUrl(Uri.parse(url));
        final res = await req.close().timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) continue;
        final j = jsonDecode(await res
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 15)));
        rates = {
          for (final e in (j['usd'] as Map).entries)
            if (e.value is num) (e.key as String).toUpperCase(): e.value as num
        };
        status = 'Rates of ${j['date']}';
        ok = true;
        await _save();
        break;
      } catch (_) {} // try the next address
    }
    client.close();
    if (!ok) {
      status = rates.isEmpty
          ? 'No internet. Tap to retry.'
          : '${status.replaceAll(' (offline)', '')} (offline)';
    }
    if (mounted) setState(() {});
  }

  String _value(int i) {
    if (i == active) return amount;
    final from = rates[codes[active]], to = rates[codes[i]];
    final a = double.tryParse(amount);
    if (from == null || to == null || a == null) return '-';
    return CalcEngine.format(
        double.parse((a * to / from).toStringAsFixed(4)));
  }

  void _key(String k) => setState(() {
        if (k == 'AC') {
          amount = '0';
        } else if (k == 'DEL') {
          amount = amount.length > 1
              ? amount.substring(0, amount.length - 1)
              : '0';
        } else if (k == '.') {
          if (!amount.contains('.')) amount += '.';
        } else if (amount.length + k.length <= 14) {
          amount = amount == '0' ? (k == '00' ? '0' : k) : amount + k;
        }
      });

  Future<void> _change(int i) async {
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(
        builder: (_) => CurrencyPicker(selected: codes)));
    if (code == null || !mounted) return;
    setState(() {
      final other = codes.indexOf(code);
      if (other >= 0) codes[other] = codes[i];
      codes[i] = code;
    });
    await _save();
  }

  Widget _row(int i) => InkWell(
        onTap: () => setState(() {
          if (i == active) return;
          final v = _value(i).replaceAll(',', '');
          amount = v == '-' ? '0' : v;
          active = i;
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(children: [
            Text(flagOf(codes[i]), style: const TextStyle(fontSize: 40)),
            InkWell(
              onTap: () => _change(i),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text('${codes[i]} ▾', style: const TextStyle(fontSize: 20)),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    child: Text(_value(i),
                        style: TextStyle(
                            fontSize: 28,
                            color: i == active
                                ? CalcColors.blue
                                : CalcColors.digit)),
                  ),
                  Text(currencies[codes[i]] ?? codes[i],
                      maxLines: 1,
                      style: const TextStyle(color: CalcColors.preview)),
                ],
              ),
            ),
          ]),
        ),
      );

  Widget _pad(String k, {int flex = 1}) => Expanded(
        flex: flex,
        child: InkWell(
          onTap: () => _key(k),
          child: Center(
            child: k == 'DEL'
                ? const Icon(Icons.backspace_outlined, color: CalcColors.blue)
                : Text(k,
                    style: TextStyle(
                        fontSize: 28,
                        color: k == 'AC' ? CalcColors.gold : CalcColors.digit)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Currency Converter')),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(children: [for (var i = 0; i < 3; i++) _row(i)]),
          ),
          TextButton(
              onPressed: _fetch,
              child: Text(status,
                  style: const TextStyle(color: CalcColors.preview))),
          Container(
            color: CalcColors.panel,
            height: MediaQuery.of(context).size.height * 0.38,
            child: Row(children: [
              Expanded(
                flex: 3,
                child: Column(children: [
                  for (final r in const [
                    ['7', '8', '9'],
                    ['4', '5', '6'],
                    ['1', '2', '3'],
                    ['00', '0', '.'],
                  ])
                    Expanded(
                        child: Row(children: [for (final k in r) _pad(k)])),
                ]),
              ),
              Expanded(child: Column(children: [_pad('AC'), _pad('DEL')])),
            ]),
          ),
        ]),
      ),
    );
  }
}
