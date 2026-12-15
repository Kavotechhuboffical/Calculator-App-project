import 'package:flutter/material.dart';

import '../theme.dart';
import 'vault_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _changePin(BuildContext context) async {
    var a = '', b = '';
    String? error;
    Widget field(String hint, ValueChanged<String> onChanged) => TextField(
          obscureText: true,
          maxLength: 8,
          keyboardType: TextInputType.number,
          onChanged: onChanged,
          decoration: InputDecoration(hintText: hint),
        );
    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Change PIN'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            field('New PIN, 4 to 8 digits', (v) => a = v),
            field('Repeat new PIN', (v) => b = v),
            if (error != null)
              Text(error!, style: const TextStyle(color: CalcColors.error)),
          ]),
          actions: [
            TextButton(
              onPressed: () async {
                // a leading 0 cannot be typed on the calculator
                if (a != b || a.startsWith('0') || !await Vault.create(a)) {
                  set(() => error = 'PINs must match and not start with 0');
                } else if (ctx.mounted) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (done == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('PIN changed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget soon(String title, String sub) => ListTile(
          enabled: false,
          title: Text(title),
          subtitle: Text(sub),
          trailing: const Text('Soon'),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(children: [
        ListTile(
          title: const Text('Change secret number'),
          subtitle: const Text('The number you type before pressing ='),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _changePin(context),
        ),
        soon('Decoy vault', 'A second number opens a harmless fake vault'),
        soon('Take intruder photos', 'After 3 wrong tries'),
        soon('Recovery question', 'If you forget your number'),
        soon('Back up vault', 'Save a locked copy to your Google account'),
        soon('App name and icon', 'Calculator (default)'),
        const ListTile(
            title: Text('About'),
            subtitle: Text('Version 1.0 · Kavo Tech Hub')),
      ]),
    );
  }
}
