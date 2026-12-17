import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';

import 'core/nfc/test_tag.dart';

import 'features/checkin/providers/spike_controller.dart';

enum _Action { read, write, submit }

void main() => runApp(const MaterialApp(home: TestTagScreen()));

class TestTagScreen extends StatefulWidget {
  const TestTagScreen({super.key});

  @override
  State<TestTagScreen> createState() => _TestTagScreenState();
}

class _TestTagScreenState extends State<TestTagScreen> {
  String status =
      'Test check-in saves only gym and tag IDs to local Supabase. No attendance is recorded.';
  bool busy = false;
  Completer<NfcTag?>? pending;
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onPause: cancel);
  }

  void cancel() {
    final scan = pending;
    if (scan != null && !scan.isCompleted) scan.complete(null);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    cancel();
    super.dispose();
  }

  Future<String> scan(_Action action) async {
    final timer = Stopwatch();
    if (!Platform.isAndroid) return 'Use an Android phone for this test.';
    final manager = NfcManager.instance;
    final result = Completer<NfcTag?>();
    pending = result;
    switch (await manager.checkAvailability()) {
      case NfcAvailability.disabled:
        return 'Turn on NFC in Settings and retry.';
      case NfcAvailability.unsupported:
        return 'This phone does not support NFC.';
      case NfcAvailability.enabled:
        break;
    }
    if (result.isCompleted) return 'Cancelled.';
    await manager.startSession(
      pollingOptions: {NfcPollingOption.iso14443},
      onDiscovered: (tag) {
        if (!result.isCompleted) {
          timer.start();
          result.complete(tag);
        }
      },
    );
    try {
      final tag = await result.future.timeout(const Duration(seconds: 20));
      if (tag == null) return 'Cancelled.';
      final ndef = NdefAndroid.from(tag);
      if (ndef == null) return 'Use an NDEF-formatted tag.';
      if (mounted) setState(() => pending = null);
      final message = await ndef.getNdefMessage();
      if (action == _Action.submit) {
        if (!mounted) return 'Cancelled.';
        setState(() => status = 'Saving local test…');
        return await submitSpike(message, timer);
      }
      return await processTestTag(
        write: action == _Action.write,
        current: message,
        writable: ndef.isWritable,
        capacity: ndef.maxSize,
        save: ndef.writeNdefMessage,
      );
    } finally {
      await manager.stopSession();
    }
  }

  Future<void> start(_Action action) async {
    setState(() {
      busy = true;
      status = action == _Action.write
          ? 'Hold the blank tag steady to write.'
          : 'Hold your phone near the tag.';
    });
    try {
      status = await scan(action);
    } on TimeoutException {
      status = 'No tag detected. Try again.';
    } catch (_) {
      status = 'NFC failed. Verify the tag before retrying.';
    } finally {
      pending = null;
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('GymTara · NFC test')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(status, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 24),
        if (busy) ...[
          const LinearProgressIndicator(),
          if (pending != null)
            TextButton(onPressed: cancel, child: const Text('Cancel')),
        ] else ...[
          FilledButton(
            onPressed: () => start(_Action.submit),
            child: const Text('Test check-in'),
          ),
          OutlinedButton(
            onPressed: () => start(_Action.read),
            child: const Text('Read tag'),
          ),
          OutlinedButton(
            onPressed: () => start(_Action.write),
            child: const Text('Write blank tag'),
          ),
        ],
      ],
    ),
  );
}
