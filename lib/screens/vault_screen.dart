import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../theme.dart';
import '../widgets/app_lock_view.dart';
import 'settings_screen.dart';

class Vault {
  static final _pin = RegExp(r'^\d{4,8}$');

  static Future<Directory> _root() => getApplicationDocumentsDirectory();
  static Future<File> _key() async => File('${(await _root()).path}/key');
  static String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  static Future<bool> exists() async => (await _key()).exists();

  static Future<bool> check(String pin) async {
    if (!_pin.hasMatch(pin) || !await exists()) return false;
    final p = (await (await _key()).readAsString()).split(':');
    return _hash(p[0], pin) == p[1];
  }

  static Future<bool> create(String pin) async {
    if (!_pin.hasMatch(pin)) return false;
    final salt = Random.secure().nextInt(1 << 32).toString();
    await (await _key()).writeAsString('$salt:${_hash(salt, pin)}');
    return true;
  }

  // Photos stay in 'vault' so ones already added are kept.
  static Future<Directory> files(String sub) async =>
      Directory('${(await _root()).path}/$sub').create(recursive: true);
}

void openVault(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => const VaultScreen()));

/// Long press on =. Creates the PIN the first time, asks for it after that.
Future<void> openVaultDoor(BuildContext context) async {
  final isNew = !await Vault.exists();
  if (!context.mounted) return;
  var typed = '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(isNew ? 'Create vault PIN' : 'Enter PIN'),
      content: TextField(
        autofocus: true,
        obscureText: true,
        maxLength: 8,
        keyboardType: TextInputType.number,
        onChanged: (v) => typed = v,
        decoration: const InputDecoration(hintText: '4 to 8 digits'),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final done =
                isNew ? await Vault.create(typed) : await Vault.check(typed);
            if (done && ctx.mounted) Navigator.pop(ctx, true);
          },
          child: const Text('OK'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) openVault(context);
}

const _navBg = Color(0xFF071A33);
const _bg = Color(0xFF071427);
const _soft = Color(0xFF0D3A4F);

class _Tab {
  const _Tab(this.name, this.icon, [this.dir, this.mime]);
  final String name;
  final IconData icon;
  final String? dir, mime;
}

const _tabs = [
  _Tab('Photos', Icons.image_outlined, 'vault', 'image/*'),
  _Tab('Video', Icons.smart_display_outlined, 'videos', 'video/*'),
  _Tab('Files', Icons.folder_outlined, 'docs', '*/*'),
  _Tab('Apps', Icons.grid_view_rounded),
  _Tab('Intruder', Icons.photo_camera_outlined),
];

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});
  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> with WidgetsBindingObserver {
  int tab = 0;
  List<File> items = [];
  bool busy = false; // the picker and share sheet also pause the app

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
    if (state == AppLifecycleState.resumed) busy = false;
    if (state == AppLifecycleState.paused && !busy) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  Future<void> _load() async {
    final wanted = tab;
    final sub = _tabs[wanted].dir;
    var list = <File>[];
    if (sub != null) {
      final dir = await Vault.files(sub);
      list = dir.listSync().whereType<File>().toList()
        ..sort((a, b) => b.path.compareTo(a.path));
    }
    if (mounted && wanted == tab) setState(() => items = list);
  }

  Future<void> _add() async {
    final t = _tabs[tab];
    busy = true;
    try {
      final picked = await openFiles(acceptedTypeGroups: [
        XTypeGroup(label: t.name, mimeTypes: [t.mime!]),
      ]);
      final dir = await Vault.files(t.dir!);
      var i = 0;
      for (final f in picked) {
        // time first for sorting, then the real name
        final to =
            '${dir.path}/${DateTime.now().microsecondsSinceEpoch}${i++}_${f.name}';
        if (f.path.isNotEmpty && await File(f.path).exists()) {
          await File(f.path).copy(to);
        } else {
          await f.saveTo(to);
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not add that file')));
      }
    } finally {
      busy = false;
    }
    await _load();
  }

  String _name(File f) {
    final n = f.path.split('/').last;
    return n.substring(n.indexOf('_') + 1);
  }

  Future<void> _share(File f) async {
    busy = true;
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
    busy = false;
  }

  Future<void> _delete(File f) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete from vault?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    await f.delete();
    await _load();
  }

  Future<void> _view(File f) async {
    final video = tab == 1;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => Scaffold(
        appBar: AppBar(actions: [
          IconButton(
              icon: const Icon(Icons.share), onPressed: () => _share(f)),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              Navigator.pop(ctx);
              await _delete(f);
            },
          ),
        ]),
        body: Center(
            child: video
                ? _Player(f)
                : InteractiveViewer(child: Image.file(f))),
      ),
    ));
  }

  Widget _body() {
    if (tab == 3) {
      return AppLockView(onLeave: () => busy = true);
    }
    if (tab == 4) return const _Note('Intruder photos are not built yet.');
    if (items.isEmpty) return const _Note('Nothing here yet');
    if (tab == 0) {
      return GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        children: [
          for (final f in items)
            GestureDetector(
              onTap: () => _view(f),
              child: Image.file(f, fit: BoxFit.cover, cacheWidth: 360),
            ),
        ],
      );
    }
    return ListView(children: [
      for (final f in items)
        ListTile(
          leading: Icon(_tabs[tab].icon, color: CalcColors.blue),
          title: Text(_name(f), maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${(f.lengthSync() / 1048576).toStringAsFixed(1)} MB'),
          onTap: () => tab == 1 ? _view(f) : _share(f),
          trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(f)),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = _tabs[tab];
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: Text(t.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        actions: [
          if (t.dir != null)
            IconButton(
                tooltip: 'Add ${t.name.toLowerCase()}',
                icon: const Icon(Icons.add),
                onPressed: _add),
          IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.tune),
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()))),
        ],
      ),
      body: Column(children: [
        Expanded(child: _body()),
      ]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: _navBg,
        indicatorColor: _soft,
        selectedIndex: tab,
        onDestinationSelected: (i) {
          setState(() {
            tab = i;
            items = [];
          });
          _load();
        },
        destinations: [
          for (final d in _tabs)
            NavigationDestination(icon: Icon(d.icon), label: d.name),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CalcColors.preview)),
        ),
      );
}

class _Player extends StatefulWidget {
  const _Player(this.file);
  final File file;
  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  late final VideoPlayerController v = VideoPlayerController.file(widget.file);

  @override
  void initState() {
    super.initState();
    v.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      v.play();
    });
  }

  @override
  void dispose() {
    v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!v.value.isInitialized) return const CircularProgressIndicator();
    return GestureDetector(
      onTap: () => v.value.isPlaying ? v.pause() : v.play(),
      child: AspectRatio(
          aspectRatio: v.value.aspectRatio, child: VideoPlayer(v)),
    );
  }
}
