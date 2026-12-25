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
  if (minutes < 60) return '$minutes minutes';
  if (minutes == 60) return '1 hour';
  final hours = minutes / 60;
  return '${minutes % 60 == 0 ? minutes ~/ 60 : hours.toStringAsFixed(1)} hours';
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
    final when = day == today
        ? 'today'
        : day == shiftDay(today, 1)
        ? 'tomorrow'
        : shortDate(next);
    return 'Next reminder $when at about ${clockLabel(next)}';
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
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 16),
              child: Text(
                'Kronoblok settings',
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
                  MergeSemantics(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Reminders',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'A nudge to fill in what you have been doing',
                                style: small,
                              ),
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
                      'Every ${intervalLabel(minutes)}',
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
                        for (final option in _defaults) '${option ~/ 60} h',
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
                          Text('30 minutes', style: small),
                          Text('24 hours', style: small),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (!current.allowed) ...[
                      Text(
                        'Notifications are turned off for calico, so reminders '
                        'cannot show.',
                        style: small.copyWith(color: ink),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: reminders.openSystemSettings,
                        child: const Text('Open notification settings'),
                      ),
                    ] else if (current.next != null)
                      Text(_nextLabel(current.next!), style: small),
                    if (reminders.onlyWhileOpen)
                      Text(
                        'On this computer, reminders come only while calico is '
                        'open or minimised.',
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
