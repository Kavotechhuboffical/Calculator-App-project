import 'package:flutter/material.dart';

import '../theme.dart';

/// First-run welcome, shown before the PIN tutorial.
Future<void> showWelcome(BuildContext context) {
  return Navigator.of(context).push(MaterialPageRoute(
    builder: (ctx) => PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Spacer(),
              Image.asset('assets/icon/icon.png', width: 96),
              const SizedBox(height: 16),
              const Text('Welcome to Calculator',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              for (final line in const [
                'Keep photos, videos and files in a PIN vault',
                'Convert currencies',
                'Use it as a normal calculator',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(line, textAlign: TextAlign.center),
                ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: CalcColors.blue,
                  foregroundColor: CalcColors.display,
                  minimumSize: const Size.fromHeight(52),
                ),
                // pop() still works with canPop false; only Back is blocked
                onPressed: () => Navigator.pop(ctx),
                child: const Text('START'),
              ),
            ]),
          ),
        ),
      ),
    ),
  ));
}
