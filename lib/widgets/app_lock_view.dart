import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// The Apps tab: switch on the apps that should ask for the PIN.
class AppLockView extends StatefulWidget {
  const AppLockView({super.key, required this.onLeave});
  final VoidCallback onLeave; // stops the vault closing while in Settings
  @override
  State<AppLockView> createState() => _AppLockViewState();
}

class _AppLockViewState extends State<AppLockView> with WidgetsBindingObserver {
  static const channel = MethodChannel('applock');
  bool usage = false, overlay = false;
  List<Map>? apps;
  Set<String> locked = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _status();
  }

  Future<void> _status() async {
    final s = await channel.invokeMapMethod<String, bool>('status');
    if (!mounted) return;
    setState(() {
      usage = s?['usage'] ?? false;
      overlay = s?['overlay'] ?? false;
    });
    // restarts the lock service if the phone stopped it
    if (usage && overlay) {
      await channel.invokeMethod('setLocked', locked.toList());
    }
  }

  Future<void> _load() async {
    locked = (await channel.invokeListMethod<String>('locked') ?? []).toSet();
    await _status();
    final list = await channel.invokeListMethod<Map>('apps');
    if (mounted) setState(() => apps = list);
  }

  Widget _allow(String title, String method) => ListTile(
        title: Text(title),
        trailing: const Text('ALLOW', style: TextStyle(color: CalcColors.blue)),
        onTap: () {
          widget.onLeave();
          channel.invokeMethod(method);
        },
      );

  @override
  Widget build(BuildContext context) {
    final list = apps;
    if (list == null) return const Center(child: CircularProgressIndicator());
    final ready = usage && overlay;
    return Column(children: [
      if (!usage) _allow('1. Allow usage access', 'openUsage'),
      if (!overlay) _allow('2. Allow display over other apps', 'openOverlay'),
      Expanded(
        child: ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final a = list[i];
            final id = a['id'] as String;
            return SwitchListTile(
              secondary: Image.memory(a['icon'] as Uint8List,
                  width: 40, gaplessPlayback: true),
              title: Text(a['name'] as String),
              value: locked.contains(id),
              onChanged: ready
                  ? (on) {
                      setState(() => on ? locked.add(id) : locked.remove(id));
                      channel.invokeMethod('setLocked', locked.toList());
                    }
                  : null,
            );
          },
        ),
      ),
    ]);
  }
}
