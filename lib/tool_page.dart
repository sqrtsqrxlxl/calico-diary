import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'calendar.dart';
import 'document_controller.dart';
import 'portable.dart' show describeError;
import 'reminder.dart' show clockLabel;
import 'theme.dart';

/// An entry a tapped home-screen widget asks for: the app's name, a slash and
/// the entry's ID. Whichever screen can show it takes it.
final launchEntry = ValueNotifier<String?>(null);

/// Takes the ID waiting in [launchEntry] if it is meant for [app].
String? takeLaunchEntry(String app) {
  final target = launchEntry.value;
  if (target == null || !target.startsWith('$app/')) return null;
  launchEntry.value = null;
  return target.substring(app.length + 1);
}

/// The route on top of [navigator], without removing anything.
Route<void>? topRoute(NavigatorState navigator) {
  Route<void>? top;
  navigator.popUntil((route) {
    top = route;
    return true;
  });
  return top;
}

/// Keeps a tool's main screen current: it follows its document, rereads the
/// file every 15 seconds and on resuming, and repaints then so that counts
/// move on when the date does.
mixin ToolPage<T extends StatefulWidget> on State<T>
    implements WidgetsBindingObserver {
  DocumentController<Object?> get source;
  Timer? _timer;

  void startPage() {
    source.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => refresh());
  }

  void stopPage() {
    _timer?.cancel();
    source.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void refresh() {
    if (!mounted) return;
    setState(() {});
    if (!source.busy) unawaited(source.refresh().catchError((Object _) {}));
  }
}

/// Runs a change and says so if it could not be saved. True when it was.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(describeError(e))));
    return false;
  }
}

/// Says what was just done, with a way back.
void offerUndo(
  BuildContext context,
  DocumentController<Object?> controller,
  String message,
) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        // With an action, Flutter otherwise leaves it up until it is tapped.
        persist: false,
        duration: noticeTime,
        content: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
        action: SnackBarAction(
          label: tr.commonUndo,
          onPressed: () async {
            // Its tool may have been left while this was still showing.
            if (controller.closed) return;
            try {
              await controller.undo();
            } catch (e) {
              messenger.showSnackBar(SnackBar(content: Text(describeError(e))));
            }
          },
        ),
      ),
    );
}

Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String detail,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr.commonDelete),
          ),
        ],
      ),
    ) ??
    false;

/// The round "More" button in a header.
class MoreButton extends StatelessWidget {
  const MoreButton({super.key, required this.items});

  /// What each line says and does. A null action greys it out.
  final List<(String, VoidCallback?)> items;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 6),
    child: PopupMenuButton<VoidCallback>(
      tooltip: tr.commonMore,
      style: IconButton.styleFrom(
        backgroundColor: sand,
        fixedSize: const Size(42, 42),
      ),
      icon: const Icon(Icons.more_horiz_rounded, size: 21),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        for (final (label, action) in items)
          PopupMenuItem(
            value: action,
            enabled: action != null,
            child: Text(
              label,
              style: label == tr.commonDelete ? TextStyle(color: danger) : null,
            ),
          ),
      ],
    ),
  );
}

/// A tool's screen: header, any error, then its content in a readable column.
class ToolScaffold extends StatelessWidget {
  const ToolScaffold({
    super.key,
    required this.title,
    required this.onHome,
    required this.child,
    this.onBack,
    this.actions = const [],
    this.error,
    this.onRetry,
    this.maxWidth = 720,
    this.fitTitle,
  });
  final String title;
  final VoidCallback onHome;

  /// Shows a back button, for a screen inside the tool.
  final VoidCallback? onBack;
  final List<Widget> actions;
  final String? error;
  final VoidCallback? onRetry;
  final double maxWidth;

  /// Whether a long title shrinks rather than being cut short. It does unless
  /// there is a back button beside it.
  final bool? fitTitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                AppHeader(
                  title: title,
                  fitTitle: fitTitle ?? onBack == null,
                  padding: const EdgeInsets.fromLTRB(4, 2, 0, 14),
                  leading: onBack == null
                      ? null
                      : Transform.translate(
                          offset: const Offset(-8, 0),
                          child: PebbleButton(
                            tooltip: tr.sharedBack,
                            icon: Icons.arrow_back_rounded,
                            onPressed: onBack,
                          ),
                        ),
                  actions: actions,
                  onHome: onHome,
                ),
                if (error != null)
                  ErrorBanner(
                    message: error!,
                    actionLabel: tr.commonReload,
                    onAction: onRetry,
                  ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The heading of a section in an editor, larger than the controls under it.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  static TextStyle get style => TextStyle(
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.2,
    color: ink,
  );
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Semantics(header: true, child: Text(text, style: style)),
  );
}

/// A row of choices, all visible at once: one tap picks one.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final option in options.entries)
        ChoiceChip(
          label: Text(option.value),
          selected: option.key == value,
          showCheckmark: false,
          selectedColor: burgundy,
          labelStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: option.key == value ? onPrimary : ink,
          ),
          onSelected: (_) => onChanged(option.key),
        ),
    ],
  );
}

/// A tappable date.
class DateButton extends StatelessWidget {
  const DateButton({
    super.key,
    required this.day,
    required this.onChanged,
    this.last,
    this.label,
  });
  final DateTime day;
  final ValueChanged<DateTime> onChanged;

  /// The latest day that can be picked.
  final DateTime? last;

  /// Shown instead of [day], while there is none yet.
  final String? label;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.calendar_today_rounded, size: 17),
    label: Text(label ?? plainDate(day)),
    onPressed: () async {
      final limit = last ?? DateTime.utc(2200, 12, 31);
      final first = DateTime.utc(1800);
      final initial = day.isAfter(limit)
          ? limit
          : day.isBefore(first)
          ? first
          : day;
      final picked = await showDatePicker(
        context: context,
        initialDate: DateTime(initial.year, initial.month, initial.day),
        firstDate: DateTime(1800),
        lastDate: DateTime(limit.year, limit.month, limit.day),
      );
      if (picked != null) onChanged(dayOf(picked));
    },
  );
}

/// The date and time of something that has already happened.
class MomentButtons extends StatelessWidget {
  const MomentButtons({
    super.key,
    required this.wall,
    required this.today,
    required this.onChanged,
  });

  /// Local wall-clock time.
  final DateTime wall;
  final DateTime today;
  final ValueChanged<DateTime> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      DateButton(
        day: dayOf(wall),
        last: today,
        onChanged: (day) => onChanged(
          DateTime(
            day.year,
            day.month,
            day.day,
            wall.hour,
            wall.minute,
            wall.second,
            wall.millisecond,
          ),
        ),
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.schedule_rounded, size: 17),
        label: Text(clockLabel(wall)),
        onPressed: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.fromDateTime(wall),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(alwaysUse24HourFormat: true),
              child: child!,
            ),
          );
          if (picked == null) return;
          onChanged(
            DateTime(
              wall.year,
              wall.month,
              wall.day,
              picked.hour,
              picked.minute,
            ),
          );
        },
      ),
    ],
  );
}

/// One figure with what it is underneath, for a row of them.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: burgundy,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Stops typing at [max] UTF-16 units, which is how the files count length.
/// `maxLength` counts whole characters instead, and one emoji can be eleven
/// units, so it alone would let through a name that cannot be saved.
class StoredLength extends TextInputFormatter {
  const StoredLength(this.max);
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue now,
  ) {
    if (now.text.length <= max ||
        now.text.length < old.text.length ||
        // Not while a word is still being composed; it is checked at the end.
        (now.composing.isValid && !now.composing.isCollapsed)) {
      return now;
    }
    // Shorten what was just typed or pasted, not the text after the cursor.
    final cursor = now.selection.isValid ? now.selection.end : now.text.length;
    final after = now.text.substring(cursor);
    final head = StringBuffer();
    for (final character in now.text.substring(0, cursor).characters) {
      if (head.length + character.length + after.length > max) break;
      head.write(character);
    }
    return TextEditingValue(
      text: '$head$after',
      selection: TextSelection.collapsed(offset: head.length),
    );
  }
}

/// Fills the height there is, so that a [Column] inside can use [Spacer] and
/// [Expanded], and scrolls when that is less than it needs. Without
/// [minHeight] the content is measured, which a list inside cannot do.
class FillOrScroll extends StatelessWidget {
  const FillOrScroll({
    super.key,
    required this.child,
    required this.padding,
    this.minHeight,
  });
  final Widget child;
  final EdgeInsets padding;
  final double? minHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final inside = Padding(padding: padding, child: child);
      return SingleChildScrollView(
        primary: false,
        child: minHeight == null
            ? ConstrainedBox(
                constraints: BoxConstraints(minHeight: room.maxHeight),
                child: IntrinsicHeight(child: inside),
              )
            : SizedBox(
                height: math.max(room.maxHeight, minHeight!),
                child: inside,
              ),
      );
    },
  );
}
