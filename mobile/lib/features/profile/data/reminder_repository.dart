import '../../../core/notifications/expiry.dart';

class ReminderRepository {
  Future<bool> permission() => Expiry.permission();
  Future<bool> openSettings() => Expiry.openSettings();
  Future<void> clear() => Expiry.clear();
  Future<bool> sync(String member, DateTime? date, {required bool enable}) =>
      Expiry.sync(member, date, enable: enable);
}
