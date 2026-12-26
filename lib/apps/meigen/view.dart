import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../calendar.dart';
import '../../document_controller.dart';
import '../../portable.dart' show describeError;
import '../../reminder.dart' show clockLabel;
import '../../theme.dart';
import '../../tool_page.dart';
import 'controller.dart';
import 'model.dart';

class MeigenHome extends StatefulWidget {
  const MeigenHome({
    super.key,
    required this.controller,
    required this.onApps,
    required this.onDataFolder,
  });
  final MeigenController controller;
  final VoidCallback onApps, onDataFolder;
  @override
  State<MeigenHome> createState() => _MeigenHomeState();
}

class _MeigenHomeState extends State<MeigenHome>
    with WidgetsBindingObserver, ToolPage {
  MeigenController get model => widget.controller;
  @override
  DocumentController<Object?> get source => model;

  final draft = TextEditingController();
  Timer? _second;

  /// This visit has had its one line, however long it stays open.
  bool submitted = false;
  bool saving = false;
  String? refusal;

  @override
  void initState() {
    super.initState();
    startPage();
    draft.addListener(_repaint);
    // Counts the wait down, and opens the composer the moment it is over.
    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (submitted || !model.eligible || _wasWaiting) _repaint();
    });
    launchEntry.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  bool _wasWaiting = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    _second?.cancel();
    launchEntry.removeListener(_follow);
    stopPage();
    draft.dispose();
    super.dispose();
  }

  void _repaint() {
    if (mounted) setState(() {});
  }

  /// Opens the line tapped on the home-screen widget.
  void _follow() {
    if (!mounted) return;
    final id = takeLaunchEntry('meigen');
    final line = id == null ? null : model.document.find(id);
    if (line == null || line.deleted) return;
    if (ModalRoute.of(context)?.isCurrent ?? false) _open(line);
  }

  void _open(MeigenLine line) => showDialog<void>(
    context: context,
    builder: (_) => _LineEditor(controller: model, line: line),
  );

  Future<void> _submit() async {
    if (saving || submitted) return;
    setState(() {
      saving = true;
      refusal = null;
    });
    try {
      await model.submit(draft.text);
      if (!mounted) return;
      submitted = true;
      draft.clear();
      FocusScope.of(context).unfocus();
    } on LineRefused catch (e) {
      refusal = e.message;
    } catch (e) {
      // The words stay in the field and no wait has started.
      refusal = '${describeError(e)} Your line was not saved.';
    } finally {
      saving = false;
      _repaint();
    }
  }

  @override
  Widget build(BuildContext context) {
    final eligible = model.eligible;
    _wasWaiting = !eligible;
    final lines = model.document.visible;
    // A line half written when another device's synced in is not taken away.
    final composing = !submitted && (eligible || draft.text.isNotEmpty);
    return ToolScaffold(
      title: 'Meigen',
      onHome: widget.onApps,
      error: model.error,
      onRetry: refresh,
      actions: [
        MoreButton(
          items: [('Data folder', widget.onDataFolder), ('Reload', refresh)],
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 28),
        children: [
          if (composing)
            SoftCard(
              radius: 28,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  LineField(
                    key: const ValueKey('meigen-line'),
                    controller: draft,
                    enabled: !saving,
                    error: refusal,
                    onRefused: (message) => setState(() => refusal = message),
                    onSubmitted: _submit,
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: saving || !eligible ? null : _submit,
                    child: const Text('Publish quote'),
                  ),
                ],
              ),
            ),
          if (!eligible)
            _Waiting(controller: model, spaced: composing)
          else if (submitted)
            SoftCard(
              color: roseWash,
              shadow: false,
              child: Text(
                'Open Meigen again to write another line.',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: burgundy,
                ),
              ),
            ),
          const SizedBox(height: 18),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                key: ValueKey('line-${line.id}'),
                onTap: () => _open(line),
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      line.text,
                      style: const TextStyle(
                        fontSize: 16.5,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${plainDate(line.day)}, ${line.time}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// How long until the next line, and when that is here.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.controller, required this.spaced});
  final MeigenController controller;
  final bool spaced;
  @override
  Widget build(BuildContext context) {
    final now = controller.clock.now();
    final unlocks = controller.document.unlocksAt!;
    // Rounded up, so it reaches 0:00 only when the wait is really over.
    final seconds = (unlocks.difference(now).inMilliseconds / 1000).ceil();
    final wall = controller.clock.local(unlocks);
    final days = daysBetween(controller.clock.today(), dayOf(wall));
    final day = switch (days) {
      0 => '',
      1 => 'tomorrow ',
      _ => '${plainDate(dayOf(wall))} ',
    };
    return Padding(
      padding: EdgeInsets.only(top: spaced ? 12 : 0),
      child: SoftCard(
        color: roseWash,
        shadow: false,
        radius: 28,
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
        child: Row(
          children: [
            Icon(Icons.hourglass_bottom_rounded, size: 28, color: accent),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _countdown(seconds),
                    key: const ValueKey('meigen-remaining'),
                    style: TextStyle(
                      fontSize: 28,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: burgundy,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'Next line $day'
                    'at ${clockLabel(wall)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "42:05", or "1:42:05" if a device with a fast clock saved the last line.
String _countdown(int seconds) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = seconds ~/ 3600, minutes = seconds % 3600 ~/ 60;
  return hours > 0
      ? '$hours:${two(minutes)}:${two(seconds % 60)}'
      : '$minutes:${two(seconds % 60)}';
}

/// A field for one line. A long one wraps so that all of it can be read, but a
/// line break never gets in: Enter saves, and a paste with one is refused.
class LineField extends StatelessWidget {
  const LineField({
    super.key,
    required this.controller,
    required this.onSubmitted,
    required this.onRefused,
    this.enabled = true,
    this.error,
  });
  final TextEditingController controller;
  final VoidCallback onSubmitted;

  /// Told why something was refused, or null once typing goes on.
  final ValueChanged<String?> onRefused;
  final bool enabled;
  final String? error;

  static final _break = RegExp('[\n\r\u000b\u000c\u0085\u2028\u2029]');

  TextEditingValue _format(TextEditingValue old, TextEditingValue next) {
    if (!next.text.contains(_break)) {
      if (error != null && next.text != old.text) onRefused(null);
      return next;
    }
    if (next.text.replaceFirst('\n', '') == old.text) {
      scheduleMicrotask(onSubmitted);
      return old;
    }
    final text = next.text.trim();
    if (text.contains(_break)) {
      onRefused('Keep it to one line. The paste had several.');
      return old;
    }
    if (error != null) onRefused(null);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    minLines: 1,
    maxLines: null,
    keyboardType: TextInputType.text,
    textInputAction: TextInputAction.done,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: [TextInputFormatter.withFunction(_format)],
    onEditingComplete: onSubmitted,
    style: const TextStyle(
      fontSize: 18,
      height: 1.4,
      fontWeight: FontWeight.w700,
    ),
    decoration: InputDecoration(
      hintText: 'One line',
      errorText: error,
      errorMaxLines: 4,
    ),
  );
}

class _LineEditor extends StatefulWidget {
  const _LineEditor({required this.controller, required this.line});
  final MeigenController controller;
  final MeigenLine line;
  @override
  State<_LineEditor> createState() => _LineEditorState();
}

class _LineEditorState extends State<_LineEditor> {
  late final text = TextEditingController(text: widget.line.text);
  bool saving = false;
  String? error;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = describeError(e);
        });
      }
    }
  }

  void _save() =>
      _run(() => widget.controller.correct(widget.line.id, text.text));

  Future<void> _delete() async {
    if (await confirmDelete(
          context,
          title: 'Delete line?',
          detail: 'This cannot be undone.',
        ) &&
        mounted) {
      await _run(() => widget.controller.remove(widget.line.id));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      '${plainDate(widget.line.day)}, ${widget.line.time}',
      style: const TextStyle(fontSize: 18),
    ),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: LineField(
          key: const ValueKey('meigen-correction'),
          controller: text,
          enabled: !saving,
          error: error,
          onRefused: (message) => setState(() => error = message),
          onSubmitted: _save,
        ),
      ),
    ),
    actionsAlignment: MainAxisAlignment.spaceBetween,
    actions: [
      TextButton(
        onPressed: saving ? null : _delete,
        child: Text('Delete', style: TextStyle(color: danger)),
      ),
      Wrap(
        alignment: WrapAlignment.end,
        children: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
    ],
  );
}
