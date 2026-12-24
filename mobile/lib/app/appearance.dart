import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'member_ui.dart';

const _store = FlutterSecureStorage();
const _key = 'gymtara.appearance';
Future<bool> readDarkMode() async {
  try {
    return await _store.read(key: _key) == 'dark';
  } catch (_) {
    return false;
  }
}

final initialDarkMode = Provider((_) => false);
final darkMode = NotifierProvider<Appearance, bool>(Appearance.new);

class Appearance extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialDarkMode);
  Future<void> _writes = Future.value();
  Future<void> change(bool dark) {
    state = dark;
    final write = _writes.then(
      (_) => _store.write(key: _key, value: dark ? 'dark' : 'light'),
    );
    _writes = write.catchError((Object _) {});
    return write;
  }
}

class AppearanceSetting extends ConsumerWidget {
  const AppearanceSetting({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    secondary: Icon(Icons.dark_mode_outlined, color: context.palette.primary),
    title: const Text('Dark mode'),
    value: ref.watch(darkMode),
    onChanged: (value) async {
      try {
        await ref.read(darkMode.notifier).change(value);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Appearance changed for this session only.'),
            ),
          );
        }
      }
    },
  );
}
