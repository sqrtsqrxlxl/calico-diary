import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'portable.dart';
import 'l10n/l10n.dart';

/// Kronoblok's repeating reminder, as this device has it.
class ReminderStatus {
  const ReminderStatus({this.minutes = 0, this.next, this.allowed = true});

  /// Minutes between reminders; 0 is off.
  final int minutes;
  final DateTime? next;

  /// False when the system blocks calico's notifications.
  final bool allowed;
}

/// The reminder belongs to the device, not to the data folder: a phone and a
/// PC sharing one folder each have their own.
abstract class Reminders {
  /// Whether reminders only come while calico is open.
  bool get onlyWhileOpen;
  Future<void> start();
  Future<ReminderStatus> status();

  /// Reminds every [minutes] from now on, or never when it is 0.
  Future<ReminderStatus> set(int minutes);
  Future<void> openSystemSettings();
}

Reminders reminders = Platform.isAndroid
    ? AndroidReminders()
    : DesktopReminders();

/// Android keeps the alarm itself, so it works with the app closed.
class AndroidReminders implements Reminders {
  @override
  bool get onlyWhileOpen => false;
  @override
  Future<void> start() async {}
  @override
  Future<ReminderStatus> status() async =>
      _read(await storageChannel.invokeMapMethod('reminderStatus'));
  @override
  Future<ReminderStatus> set(int minutes) async => _read(
    await storageChannel.invokeMapMethod('reminderSet', {'minutes': minutes}),
  );
  @override
  Future<void> openSystemSettings() =>
      storageChannel.invokeMethod<void>('notificationSettings');

  static ReminderStatus _read(Map<String, dynamic>? value) {
    final next = value!['next'] as int;
    return ReminderStatus(
      minutes: value['minutes'] as int,
      next: next == 0 ? null : DateTime.fromMillisecondsSinceEpoch(next),
      allowed: value['allowed'] as bool,
    );
  }
}

/// Windows: checked twice a minute while calico is running, minimised or not.
class DesktopReminders implements Reminders {
  DesktopReminders({
    this.file,
    this.notify = _notify,
    this.clock = DateTime.now,
  });
  File? file;
  final Future<void> Function(String title, String body) notify;
  final DateTime Function() clock;
  ReminderStatus _status = const ReminderStatus();
  Timer? _timer;

  @override
  bool get onlyWhileOpen => true;

  @override
  Future<void> start() async {
    try {
      file ??= File('${(await appSupportDirectory()).path}/reminder.json');
      if (await file!.exists()) {
        final config = jsonDecode(await file!.readAsString()) as Map;
        final minutes = config['minutes'] as int;
        if (minutes > 0 && minutes <= 24 * 60) {
          // One that came due while calico was closed is skipped.
          _status = ReminderStatus(
            minutes: minutes,
            next: _after(
              DateTime.fromMillisecondsSinceEpoch(config['next'] as int),
              minutes,
            ),
          );
        }
      }
    } catch (_) {
      // An unreadable file only turns the reminder off, never stops the app.
    }
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => check());
  }

  void stop() => _timer?.cancel();

  /// The first due time from now on that keeps the rhythm of [due]. It is
  /// never more than one interval away, even when the clock was set back.
  DateTime _after(DateTime due, int minutes) {
    final late = clock().difference(due);
    final step = Duration(minutes: minutes);
    if (late < -step) return clock().add(step);
    if (late.isNegative) return due;
    return due.add(step * (late.inMicroseconds ~/ step.inMicroseconds + 1));
  }

  /// Shows the reminder if it is due.
  Future<void> check() async {
    final due = _status.next;
    if (due == null) return;
    final minutes = _status.minutes;
    if (clock().isBefore(due)) {
      final next = _after(due, minutes);
      if (next == due) return;
      _status = ReminderStatus(minutes: minutes, next: next);
      try {
        await _save();
      } catch (_) {
        // Kept for as long as calico stays open.
      }
      return;
    }
    _status = ReminderStatus(minutes: minutes, next: _after(due, minutes));
    final since = due.subtract(Duration(minutes: minutes));
    try {
      await notify(tr.reminderTitle, tr.reminderBody(time: clockLabel(since)));
      await _save();
    } catch (_) {
      // The next one is already set.
    }
  }

  @override
  Future<ReminderStatus> status() async => _status;

  @override
  Future<ReminderStatus> set(int minutes) async {
    _status = minutes == 0
        ? const ReminderStatus()
        : ReminderStatus(
            minutes: minutes,
            next: clock().add(Duration(minutes: minutes)),
          );
    await _save();
    return _status;
  }

  Future<void> _save() async {
    if (file == null) return;
    await saveDeviceSettings(file!, {
      'minutes': _status.minutes,
      'next': _status.next?.millisecondsSinceEpoch ?? 0,
    });
  }

  @override
  Future<void> openSystemSettings() async {}

  static Future<void> _notify(String title, String body) => storageChannel
      .invokeMethod<void>('notify', {'title': title, 'body': body});
}

String clockLabel(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

/// The app a tapped reminder asks for, once; null when nothing was tapped.
Future<String?> takeLaunchTarget() async {
  try {
    return await storageChannel.invokeMethod<String>('takeLaunchTarget');
  } catch (_) {
    return null;
  }
}
