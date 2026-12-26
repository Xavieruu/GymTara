import 'package:flutter/services.dart';

class Expiry {
  static const channel = MethodChannel('gymtara/expiry');

  // The API returns a Manila calendar date. 09:00 Manila is 01:00 UTC.
  static int? alarm(DateTime? date) => date == null
      ? null
      : DateTime.utc(date.year, date.month, date.day, 1).millisecondsSinceEpoch;

  static Future<bool> sync(
    String member,
    DateTime? date, {
    bool enable = false,
  }) async {
    try {
      return await channel.invokeMethod<bool>('sync', {
            'member': member,
            'expiry': alarm(date),
            'enable': enable,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> permission() async =>
      await channel.invokeMethod<bool>('permission') ?? false;

  static Future<bool> openSettings() async =>
      await channel.invokeMethod<bool>('settings') ?? false;

  static Future<void> clear() async {
    try {
      await channel.invokeMethod<bool>('clear');
    } on MissingPluginException {
      return;
    }
  }
}
