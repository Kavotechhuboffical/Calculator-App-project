import 'package:flutter/material.dart';

import '../theme.dart';

const currencies = <String, String>{
  'AED': 'UAE Dirham',
  'AOA': 'Angolan Kwanza',
  'ARS': 'Argentine Peso',
  'AUD': 'Australian Dollar',
  'AZN': 'Azerbaijani Manat',
  'BAM': 'Bosnian Convertible Mark',
  'BDT': 'Bangladeshi Taka',
  'BGN': 'Bulgarian Lev',
  'BHD': 'Bahraini Dinar',
  'BRL': 'Brazilian Real',
  'BWP': 'Botswana Pula',
  'CAD': 'Canadian Dollar',
  'CHF': 'Swiss Franc',
  'CLP': 'Chilean Peso',
  'CNY': 'Chinese Yuan',
  'COP': 'Colombian Peso',
  'CZK': 'Czech Koruna',
  'DKK': 'Danish Krone',
  'DZD': 'Algerian Dinar',
  'EGP': 'Egyptian Pound',
  'ETB': 'Ethiopian Birr',
  'EUR': 'Euro',
  'GBP': 'British Pound',
  'GHS': 'Ghanaian Cedi',
  'GMD': 'Gambian Dalasi',
  'GNF': 'Guinean Franc',
  'HKD': 'Hong Kong Dollar',
  'HUF': 'Hungarian Forint',
  'IDR': 'Indonesian Rupiah',
  'ILS': 'Israeli Shekel',
  'INR': 'Indian Rupee',
  'JPY': 'Japanese Yen',
  'KES': 'Kenyan Shilling',
  'KRW': 'South Korean Won',
  'KWD': 'Kuwaiti Dinar',
  'LRD': 'Liberian Dollar',
  'MAD': 'Moroccan Dirham',
  'MXN': 'Mexican Peso',
  'MYR': 'Malaysian Ringgit',
  'MZN': 'Mozambican Metical',
  'NAD': 'Namibian Dollar',
  'NGN': 'Nigerian Naira',
  'NOK': 'Norwegian Krone',
  'NZD': 'New Zealand Dollar',
  'PHP': 'Philippine Peso',
  'PKR': 'Pakistani Rupee',
  'PLN': 'Polish Zloty',
  'QAR': 'Qatari Riyal',
  'RUB': 'Russian Ruble',
  'RWF': 'Rwandan Franc',
  'SAR': 'Saudi Riyal',
  'SEK': 'Swedish Krona',
  'SGD': 'Singapore Dollar',
  'SLE': 'Sierra Leonean Leone',
  'THB': 'Thai Baht',
  'TRY': 'Turkish Lira',
  'TZS': 'Tanzanian Shilling',
  'UGX': 'Ugandan Shilling',
  'USD': 'United States Dollar',
  'VND': 'Vietnamese Dong',
  'XAF': 'Central African CFA',
  'XOF': 'West African CFA',
  'ZAR': 'South African Rand',
  'ZMW': 'Zambian Kwacha',
};

/// Flag emoji from the first two letters of the code. CFA francs have none.
String flagOf(String code) => code.startsWith('X')
    ? '🌍'
    : String.fromCharCodes(
        code.substring(0, 2).codeUnits.map((u) => u + 0x1F1A5));

class CurrencyPicker extends StatefulWidget {
  const CurrencyPicker({super.key, required this.selected});
  final List<String> selected;
  @override
  State<CurrencyPicker> createState() => _CurrencyPickerState();
}

class _CurrencyPickerState extends State<CurrencyPicker> {
  final scroll = ScrollController();
  String query = '';

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = query.toLowerCase();
    final all = currencies.keys
        .where((c) => '$c ${currencies[c]}'.toLowerCase().contains(q))
        .toList()
      ..sort();
    // A String is a code; a one-item list is a section header.
    final rows = <Object>[];
    final offsets = <String, double>{};
    var y = 0.0;
    void header(String h) {
      offsets[h] = y;
      rows.add([h]);
      y += 36;
    }

    void item(String c) {
      rows.add(c);
      y += 64;
    }

    if (q.isEmpty) {
      header('#');
      widget.selected.forEach(item);
    }
    var letter = '';
    for (final c in all) {
      if (c[0] != letter) header(letter = c[0]);
      item(c);
    }

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
              hintText: 'Change currency',
              border: InputBorder.none,
              suffixIcon: Icon(Icons.search)),
        ),
      ),
      body: Row(children: [
        Expanded(
          child: ListView.builder(
            controller: scroll,
            itemCount: rows.length,
            itemBuilder: (context, i) {
              final r = rows[i];
              if (r is List) {
                return SizedBox(
                  height: 36,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, top: 8),
                    child: Text(r.first as String,
                        style: const TextStyle(color: CalcColors.preview)),
                  ),
                );
              }
              final c = r as String;
              return SizedBox(
                height: 64,
                child: ListTile(
                  leading:
                      Text(flagOf(c), style: const TextStyle(fontSize: 32)),
                  title: Text('${currencies[c] ?? c}  $c',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: widget.selected.contains(c)
                      ? const Icon(Icons.check, color: CalcColors.blue)
                      : null,
                  onTap: () => Navigator.pop(context, c),
                ),
              );
            },
          ),
        ),
        SizedBox(
          width: 24,
          child: Column(children: [
            for (final e in offsets.entries)
              Flexible(
                child: GestureDetector(
                  onTap: () => scroll.jumpTo(
                      e.value.clamp(0, scroll.position.maxScrollExtent).toDouble()),
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Text(e.key,
                          style: const TextStyle(color: CalcColors.blue)),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
