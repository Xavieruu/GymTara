import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/providers/membership_providers.dart';
import '../data/reminder_repository.dart';

final reminderRepository = Provider((_) => ReminderRepository());
final reminders = Provider.autoDispose.family<ReminderController, String>((
  ref,
  member,
) {
  final controller = ReminderController(member, ref.watch(reminderRepository));
  ref.onDispose(controller.dispose);
  ref.listen(homeProvider(member), (_, next) {
    if (next.isLoading || next.hasError) return;
    final home = next.value;
    if (home != null) {
      controller.refresh(home.status == 'active' ? home.expiry : null);
    }
  }, fireImmediately: true);
  return controller;
});

class ReminderController extends ChangeNotifier {
  ReminderController(this.member, this._repository);
  final String member;
  final ReminderRepository _repository;
  bool enabled = false, busy = false;
  bool _disposed = false;
  DateTime? _latest;
  String? error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void refresh(DateTime? expiry) {
    _latest = expiry;
    if (!busy) _sync();
  }

  Future<void> toggle(bool value) => _sync(toggle: value);

  Future<void> _sync({bool? toggle}) async {
    if (busy || _disposed) return;
    busy = true;
    notifyListeners();
    try {
      if (toggle == false) {
        await _repository.clear();
        enabled = false;
        error = null;
        return;
      }
      final permission = toggle == true && await _repository.permission();
      if (_disposed) return;
      // Coalesce membership changes while Android is processing the previous date.
      DateTime? sent;
      do {
        sent = _latest;
        enabled = await _repository.sync(member, sent, enable: permission);
      } while (!_disposed && sent != _latest);
      if (toggle == true && !enabled) {
        error = 'Allow GymTara notifications in Android settings.';
      } else if (enabled || toggle == true) {
        error = null;
      }
    } catch (_) {
      error = 'Could not update reminders. Try again.';
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }
}
