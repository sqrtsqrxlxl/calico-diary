import 'package:flutter/material.dart';

import 'model.dart';
import 'portable.dart';
import 'reminder.dart';
import 'theme.dart';

Future<void> showKronoblokSettings(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const KronoblokSettings(),
    );

/// "4 hours", "1 hour", "30 minutes", "2.5 hours".
String intervalLabel(int minutes) {
  if (minutes < 60) return tr.reminderMinutes(n: minutes);
  if (minutes == 60) return tr.reminder1Hour;
  final hours = minutes / 60;
  return tr.reminderHours(
    hours: minutes % 60 == 0 ? '${minutes ~/ 60}' : hours.toStringAsFixed(1),
  );
}

/// Kronoblok's own settings: how often to be reminded to fill in the day.
class KronoblokSettings extends StatefulWidget {
  const KronoblokSettings({super.key});
  @override
  State<KronoblokSettings> createState() => _KronoblokSettingsState();
}

class _KronoblokSettingsState extends State<KronoblokSettings>
    with WidgetsBindingObserver {
  static const _defaults = [60, 240, 360, 720];
  static const _first = 240;

  /// The slider moves by one Kronoblok block, up to a full day.
  static const _step = 30, _longest = 24 * 60;

  ReminderStatus? status;
  int minutes = _first;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _run(reminders.status);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the system's notification settings, perhaps.
    if (state == AppLifecycleState.resumed) _run(reminders.status);
  }

  Future<void> _run(Future<ReminderStatus> Function() action) async {
    try {
      final next = await action();
      if (!mounted) return;
      setState(() {
        status = next;
        error = null;
        if (next.minutes > 0) minutes = next.minutes;
      });
    } catch (e) {
      if (mounted) setState(() => error = describeError(e));
    }
  }

  void _choose(int value) {
    setState(() => minutes = value);
    _run(() => reminders.set(value));
  }

  String _nextLabel(DateTime next) {
    final today = calendarDay(DateTime.now());
    final day = calendarDay(next);
    final time = clockLabel(next);
    if (day == today) return tr.reminderToday(time: time);
    if (day == shiftDay(today, 1)) return tr.reminderTomorrow(time: time);
    return tr.reminderNextDate(date: shortDate(next), time: time);
  }

  @override
  Widget build(BuildContext context) {
    final current = status;
    final on = current != null && current.minutes > 0;
    final small = TextStyle(fontSize: 13.5, height: 1.4, color: muted);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(left: 4, bottom: 16),
              child: Text(
                tr.kronoKronoblokSettings,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: ErrorBanner(message: error!),
              ),
            SoftCard(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchRow(
                    onTap: current == null
                        ? null
                        : () => _run(() => reminders.set(on ? 0 : minutes)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr.reminderReminders,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(tr.reminderANudgeToFillInWhat, style: small),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Switch(
                          value: on,
                          onChanged: current == null
                              ? null
                              : (value) => _run(
                                  () => reminders.set(value ? minutes : 0),
                                ),
                        ),
                      ],
                    ),
                  ),
                  if (on) ...[
                    const SizedBox(height: 18),
                    Text(
                      tr.reminderEvery(interval: intervalLabel(minutes)),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: burgundy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    PillTabs(
                      labels: [
                        for (final option in _defaults)
                          tr.reminderH(n: option ~/ 60),
                      ],
                      // None is lit while the slider is between them.
                      selected: _defaults.indexOf(minutes),
                      onSelected: (i) => _choose(_defaults[i]),
                    ),
                    const SizedBox(height: 10),
                    Slider(
                      value: minutes.toDouble(),
                      min: _step.toDouble(),
                      max: _longest.toDouble(),
                      divisions: _longest ~/ _step - 1,
                      label: intervalLabel(minutes),
                      semanticFormatterCallback: (value) =>
                          intervalLabel(value.round()),
                      onChanged: (value) =>
                          setState(() => minutes = value.round()),
                      onChangeEnd: (value) => _choose(value.round()),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(tr.reminder30Minutes, style: small),
                          Text(tr.reminder24Hours, style: small),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (!current.allowed) ...[
                      Text(
                        tr.reminderNotificationsAreOffForCalicoReminders,
                        style: small.copyWith(color: ink),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: reminders.openSystemSettings,
                        child: Text(tr.reminderOpenNotificationSettings),
                      ),
                    ] else if (current.next != null)
                      Text(_nextLabel(current.next!), style: small),
                    if (reminders.onlyWhileOpen)
                      Text(
                        tr.reminderOnThisComputerRemindersWorkWhile,
                        style: small,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
