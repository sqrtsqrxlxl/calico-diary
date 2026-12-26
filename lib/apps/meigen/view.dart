import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../calendar.dart';
import '../../card_style.dart';
import '../../document_controller.dart';
import '../../emoji_picker.dart';
import '../../model.dart' show cardColor;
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
  LineStyle look = const LineStyle();
  bool styling = false;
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
      await model.submit(draft.text, look);
      if (!mounted) return;
      submitted = true;
      draft.clear();
      look = const LineStyle();
      styling = false;
      FocusScope.of(context).unfocus();
    } on LineRefused catch (e) {
      refusal = e.message;
    } catch (e) {
      // The words stay in the field and no wait has started.
      refusal = tr.meigenYourLineWasnTSaved(error: describeError(e));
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
      error: model.error ?? model.skipped,
      onRetry: refresh,
      actions: [
        MoreButton(
          items: [
            (tr.commonDataFolder, widget.onDataFolder),
            (tr.commonReload, refresh),
          ],
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 28),
        children: [
          if (composing)
            LineCard(
              style: look,
              radius: 28,
              padding: const EdgeInsets.all(18),
              builder: (context, colours) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (look.emoji.isNotEmpty) _Emoji(look.emoji),
                  LineField(
                    key: const ValueKey('meigen-line'),
                    controller: draft,
                    enabled: !saving,
                    error: refusal,
                    onRefused: (message) => setState(() => refusal = message),
                    onSubmitted: _submit,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      IconButton(
                        tooltip: tr.meigenLook,
                        isSelected: styling,
                        style: IconButton.styleFrom(
                          backgroundColor: colours.wash,
                          foregroundColor: colours.count,
                        ),
                        onPressed: () => setState(() => styling = !styling),
                        icon: const Icon(Icons.palette_outlined, size: 21),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: saving || !eligible ? null : _submit,
                        child: Text(tr.meigenPublish),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (composing && styling)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SoftCard(
                child: StyleFields(
                  value: look,
                  onChanged: (next) => setState(() => look = next),
                ),
              ),
            ),
          if (!eligible)
            _Waiting(controller: model, spaced: composing)
          else if (submitted)
            SoftCard(
              color: roseWash,
              shadow: false,
              child: Text(
                tr.meigenReopenMeigenToWriteYourNext,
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
              child: LineCard(
                key: ValueKey('line-${line.id}'),
                style: line.style,
                onTap: () => _open(line),
                builder: (context, colours) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (line.style.emoji.isNotEmpty) _Emoji(line.style.emoji),
                    Text(
                      line.text,
                      style: TextStyle(
                        fontFamilyFallback: cjkFonts(line.text),
                        fontSize: 23,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: colours.main,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      tr.daymarkTime(
                        date: plainDate(line.day),
                        time: line.time,
                      ),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: colours.quiet,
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

class _Emoji extends StatelessWidget {
  const _Emoji(this.emoji);
  final String emoji;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(emoji, style: const TextStyle(fontSize: 32, height: 1.2)),
  );
}

/// A card in a line's own colour and pattern.
class LineCard extends StatelessWidget {
  const LineCard({
    super.key,
    required this.style,
    required this.builder,
    this.onTap,
    this.radius = 22,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 14),
  });
  final LineStyle style;
  final Widget Function(BuildContext context, CardInk colours) builder;
  final VoidCallback? onTap;
  final double radius;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final color = cardColor(style.color);
    final fill = color == null ? null : Color(color);
    return SoftCard(
      color: fill,
      radius: radius,
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: CustomPaint(
        painter: PatternPainter(style.pattern, patternInk(fill)),
        child: Padding(
          padding: padding,
          child: builder(
            context,
            fill == null ? CardInk.plain : CardInk.on(fill),
          ),
        ),
      ),
    );
  }
}

/// The controls for how a line looks.
class StyleFields extends StatelessWidget {
  const StyleFields({super.key, required this.value, required this.onChanged});
  final LineStyle value;
  final ValueChanged<LineStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    final LineStyle(:emoji, :pattern) = value;
    final color = cardColor(value.color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EmojiButton(
          value: emoji,
          onChanged: (next) =>
              onChanged(LineStyle(emoji: next, color: color, pattern: pattern)),
        ),
        const SizedBox(height: 24),
        FieldLabel(tr.commonColour),
        ColorField(
          value: color,
          onChanged: (next) =>
              onChanged(LineStyle(emoji: emoji, color: next, pattern: pattern)),
        ),
        const SizedBox(height: 24),
        FieldLabel(tr.meigenPattern),
        PatternField(
          value: pattern,
          color: color,
          onChanged: (next) =>
              onChanged(LineStyle(emoji: emoji, color: color, pattern: next)),
        ),
      ],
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
    final unlocks = controller.unlocksAt!;
    // Rounded up, so it reaches 0:00 only when the wait is really over.
    final seconds = (unlocks.difference(now).inMilliseconds / 1000).ceil();
    final wall = controller.clock.local(unlocks);
    final days = daysBetween(controller.clock.today(), dayOf(wall));
    final time = clockLabel(wall);
    final next = switch (days) {
      0 => tr.nextLineToday(time: time),
      1 => tr.nextLineTomorrow(time: time),
      _ => tr.meigenNextDated(date: plainDate(dayOf(wall)), time: time),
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
                    next,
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
      onRefused(tr.meigenKeepItToOneLineThe);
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
    style: TextStyle(
      fontFamilyFallback: cjkFonts(controller.text),
      fontSize: 22,
      height: 1.35,
      fontWeight: FontWeight.w700,
    ),
    decoration: InputDecoration(
      hintText: tr.meigenOneLine,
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
  late LineStyle look = widget.line.style;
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
      _run(() => widget.controller.correct(widget.line.id, text.text, look));

  Future<void> _delete() async {
    if (await confirmDelete(
          context,
          title: tr.meigenDeleteLine,
          detail: tr.commonThisCannotBeUndone,
        ) &&
        mounted) {
      await _run(() => widget.controller.remove(widget.line.id));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      tr.daymarkTime(date: plainDate(widget.line.day), time: widget.line.time),
      style: const TextStyle(fontSize: 18),
    ),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LineCard(
              style: look,
              padding: const EdgeInsets.all(14),
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (look.emoji.isNotEmpty) _Emoji(look.emoji),
                  LineField(
                    key: const ValueKey('meigen-correction'),
                    controller: text,
                    enabled: !saving,
                    error: error,
                    onRefused: (message) => setState(() => error = message),
                    onSubmitted: _save,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            StyleFields(
              value: look,
              onChanged: (next) => setState(() => look = next),
            ),
          ],
        ),
      ),
    ),
    actionsAlignment: MainAxisAlignment.spaceBetween,
    actions: [
      TextButton(
        onPressed: saving ? null : _delete,
        child: Text(tr.commonDelete, style: TextStyle(color: danger)),
      ),
      Wrap(
        alignment: WrapAlignment.end,
        children: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(tr.commonCancel),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: saving ? null : _save,
            child: Text(tr.commonSave),
          ),
        ],
      ),
    ],
  );
}
