import 'package:flutter/material.dart';
import '../../calendar.dart';
import '../../document_controller.dart';
import '../../model.dart' show newId;
import '../../portable.dart' show describeError;
import '../../reminder.dart' show clockLabel;
import '../../theme.dart';
import '../../tool_page.dart';
import 'controller.dart';
import 'decimal.dart';
import 'model.dart';

const _numberKeyboard = TextInputType.numberWithOptions(
  decimal: true,
  signed: true,
);

/// Reads a typed amount. Some phone keyboards only offer a comma, so one that
/// can only be a decimal comma is taken as such; "1,000" is refused, not
/// guessed at.
Decimal parseAmount(String typed) {
  // Chinese and Japanese keyboards can type full-width digits and signs.
  final text = typed.replaceAllMapped(
    RegExp('[\uff0b\uff0c\uff0d\uff0e\uff10-\uff19]'),
    (match) => String.fromCharCode(match[0]!.codeUnitAt(0) - 0xfee0),
  );
  final comma = RegExp(
    r'^\s*[+\-\u2212]?(0?,\d+|\d+,\d{1,2}|\d+,\d{4,})\s*$',
  ).hasMatch(text);
  return Decimal.parse(comma ? text.replaceFirst(',', '.') : text);
}

class TallyHome extends StatefulWidget {
  const TallyHome({
    super.key,
    required this.controller,
    required this.onApps,
    required this.onDataFolder,
  });
  final TallyController controller;
  final VoidCallback onApps, onDataFolder;
  @override
  State<TallyHome> createState() => _TallyHomeState();
}

class _TallyHomeState extends State<TallyHome>
    with WidgetsBindingObserver, ToolPage {
  TallyController get model => widget.controller;
  @override
  DocumentController<Object?> get source => model;

  @override
  void initState() {
    super.initState();
    startPage();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    stopPage();
    super.dispose();
  }

  Future<void> _add() => _edit(context, model);

  @override
  Widget build(BuildContext context) {
    final counters = model.document.counters;
    return ToolScaffold(
      title: 'Tally',
      onHome: widget.onApps,
      error: model.error,
      onRetry: refresh,
      actions: [
        MoreButton(
          items: [
            (tr.commonDataFolder, widget.onDataFolder),
            (tr.commonReload, refresh),
            (
              tr.commonUndo,
              model.canUndo ? () => attempt(context, model.undo) : null,
            ),
          ],
        ),
        PebbleButton(
          tooltip: tr.tallyAddCounter,
          onPressed: _add,
          icon: Icons.add_rounded,
          filled: true,
        ),
      ],
      child: counters.isEmpty
          ? EmptyState(
              icon: Icons.exposure_rounded,
              title: tr.tallyNoCountersYet,
              action: FilledButton.icon(
                onPressed: _add,
                icon: const Icon(Icons.add, size: 18),
                label: Text(tr.tallyAddCounter),
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(top: 4, bottom: 28),
              children: [
                for (final counter in counters)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _CounterCard(
                      key: ValueKey('counter-${counter.id}'),
                      counter: counter,
                      model: model,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CounterDetail(
                            controller: model,
                            id: counter.id,
                            onApps: widget.onApps,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

Future<void> _edit(
  BuildContext context,
  TallyController model, [
  Counter? counter,
]) => showDialog<void>(
  context: context,
  builder: (_) => CounterEditor(controller: model, counter: counter),
);

Future<bool> _change(
  BuildContext context,
  TallyController model,
  Counter counter,
  Decimal amount,
) async {
  final saved = await attempt(context, () => model.add(counter.id, amount));
  if (saved && context.mounted) {
    offerUndo(
      context,
      model,
      '${counter.measure(amount.signed)} · ${counter.name}',
    );
  }
  return saved;
}

/// The round minus and plus beside a counter.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.plus,
    required this.label,
    required this.onPressed,
  });
  final bool plus;
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: plus ? burgundy : sand,
      foregroundColor: plus ? onPrimary : ink,
      fixedSize: const Size(50, 50),
    ),
    icon: Icon(plus ? Icons.add_rounded : Icons.remove_rounded, size: 25),
  );
}

/// A total with its unit beside it, wrapping under when there is no room.
class _Total extends StatelessWidget {
  const _Total({required this.counter, required this.size});
  final Counter counter;
  final double size;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: counter.total.label,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: burgundy,
          ),
        ),
        if (counter.unit.isNotEmpty)
          TextSpan(
            text: ' ${counter.unit}',
            style: TextStyle(
              fontSize: size * .4 + 4,
              fontWeight: FontWeight.w700,
              color: muted,
            ),
          ),
      ],
    ),
    key: ValueKey('total-${counter.id}'),
    style: const TextStyle(height: 1.15),
  );
}

class _CounterCard extends StatelessWidget {
  const _CounterCard({
    super.key,
    required this.counter,
    required this.model,
    required this.onTap,
  });
  final Counter counter;
  final TallyController model;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final today = counter.current(TallyPeriod.day, model.clock);
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  counter.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                _Total(counter: counter, size: 27),
                if (!today.isZero)
                  Text(
                    tr.tallyToday(amount: today.signed),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _StepButton(
            plus: false,
            label: tr.tallySubtract(
              amount: counter.measure(counter.step.label),
            ),
            onPressed: () => _change(context, model, counter, -counter.step),
          ),
          const SizedBox(width: 6),
          _StepButton(
            plus: true,
            label: tr.tallyAdd(amount: counter.measure(counter.step.label)),
            onPressed: () => _change(context, model, counter, counter.step),
          ),
        ],
      ),
    );
  }
}

class CounterDetail extends StatefulWidget {
  const CounterDetail({
    super.key,
    required this.controller,
    required this.id,
    required this.onApps,
  });
  final TallyController controller;
  final String id;
  final VoidCallback onApps;
  @override
  State<CounterDetail> createState() => _CounterDetailState();
}

class _CounterDetailState extends State<CounterDetail> {
  TallyController get model => widget.controller;
  final amount = TextEditingController();
  String? amountError;

  @override
  void initState() {
    super.initState();
    model.addListener(_changed);
  }

  @override
  void dispose() {
    model.removeListener(_changed);
    amount.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Applies the typed amount, or one step when nothing is typed.
  Future<void> _adjust(Counter counter, {required bool plus}) async {
    var value = counter.step;
    final typed = amount.text.trim();
    if (typed.isNotEmpty) {
      try {
        value = parseAmount(typed);
        if (value.isZero) throw FormatException(tr.tallyEnterAnAmount);
      } on FormatException catch (e) {
        setState(() => amountError = e.message);
        return;
      }
    }
    setState(() => amountError = null);
    if (await _change(context, model, counter, plus ? value : -value) &&
        mounted &&
        typed.isNotEmpty &&
        amount.text.trim() == typed) {
      amount.clear();
      setState(() {});
    }
  }

  Future<void> _delete(Counter counter) async {
    if (!await confirmDelete(
      context,
      title: tr.tallyDeleteCounter,
      detail: tr.tallyAndItsEntireHistoryWillBe(name: counter.name),
    )) {
      return;
    }
    if (!mounted) return;
    if (await attempt(context, () => model.remove(counter.id)) && mounted) {
      offerUndo(context, model, tr.daymarkDeleted(title: counter.name));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final counter = model.document.find(widget.id);
    void home() {
      Navigator.pop(context);
      widget.onApps();
    }

    if (counter == null) {
      return ToolScaffold(
        title: '',
        onBack: () => Navigator.pop(context),
        onHome: home,
        child: EmptyState(
          icon: Icons.exposure_rounded,
          title: tr.tallyThisCounterWasDeleted,
        ),
      );
    }
    // The app's own first day of the week, which its calendars use too.
    final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final weekStart = first == 0 ? DateTime.sunday : first;
    final today = model.clock.today();
    final daily = counter.sums(TallyPeriod.day, model.clock);
    final changes = counter.changes.toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    final days = <DateTime, List<TallyChange>>{};
    for (final change in changes) {
      (days[dayOf(change.wall(model.clock))] ??= []).add(change);
    }
    // After a journey the days can overlap, so they are put in order by date.
    final byDay = days.entries.toList()..sort((a, b) => b.key.compareTo(a.key));
    return ToolScaffold(
      title: counter.name,
      onBack: () => Navigator.pop(context),
      onHome: home,
      error: model.error,
      actions: [
        PebbleButton(
          tooltip: tr.commonEdit,
          icon: Icons.edit_outlined,
          onPressed: () => _edit(context, model, counter),
        ),
        MoreButton(items: [(tr.commonDelete, () => _delete(counter))]),
      ],
      child: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 28),
        children: [
          SoftCard(
            radius: 28,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr.tallyAllTime,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
                _Total(counter: counter, size: 46),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StepButton(
                      plus: false,
                      label: tr.tallyTakeAway,
                      onPressed: () => _adjust(counter, plus: false),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('tally-amount'),
                        controller: amount,
                        keyboardType: _numberKeyboard,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: InputDecoration(
                          hintText: counter.step.label,
                          errorText: amountError,
                          errorMaxLines: 3,
                          isDense: true,
                          contentPadding: const EdgeInsets.all(14),
                        ),
                        onSubmitted: (_) => _adjust(counter, plus: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _StepButton(
                      plus: true,
                      label: tr.tallyAddButton,
                      onPressed: () => _adjust(counter, plus: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, (label, period)) in [
                  (tr.commonToday, TallyPeriod.day),
                  (tr.tallyThisWeek, TallyPeriod.week),
                  (tr.tallyThisMonth, TallyPeriod.month),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: label,
                      value: counter
                          .current(period, model.clock, weekStart: weekStart)
                          .signed,
                    ),
                  ),
                ],
              ],
            ),
          ),
          for (final day in byDay) ...[
            SectionLabel(
              _dayLabel(day.key, today),
              trailing: daily[day.key]!.signed,
            ),
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final change in day.value)
                    ListTile(
                      key: ValueKey('change-${change.id}'),
                      shape: const RoundedRectangleBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                      ),
                      title: Text(
                        counter.measure(change.amount.signed),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      trailing: Text(
                        clockLabel(change.wall(model.clock)),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => _ChangeEditor(
                          controller: model,
                          counter: counter,
                          change: change,
                          onDeleted: () =>
                              offerUndo(context, model, tr.tallyDeletedAChange),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _dayLabel(DateTime day, DateTime today) => day == today
    ? tr.commonToday
    : day == addDays(today, -1)
    ? tr.commonYesterday
    : longDate(day);

class CounterEditor extends StatefulWidget {
  const CounterEditor({super.key, required this.controller, this.counter});
  final TallyController controller;
  final Counter? counter;
  @override
  State<CounterEditor> createState() => _CounterEditorState();
}

class _CounterEditorState extends State<CounterEditor> {
  late final name = TextEditingController(text: widget.counter?.name ?? '');
  late final unit = TextEditingController(text: widget.counter?.unit ?? '');
  late final step = TextEditingController(
    text: '${widget.counter?.step ?? Decimal.one}',
  );
  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    unit.dispose();
    step.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      if (name.text.trim().isEmpty) {
        throw FormatException(tr.tallyEnterAName);
      }
      final size = parseAmount(step.text);
      if (size.compareTo(Decimal.zero) <= 0) {
        throw FormatException(tr.tallyTheStepMustBeMoreThan);
      }
      setState(() {
        saving = true;
        error = null;
      });
      await widget.controller.save(
        Counter(
          id: widget.counter?.id ?? newId(),
          name: name.text.trim(),
          unit: unit.text.trim(),
          step: size,
          createdAt:
              widget.counter?.createdAt ?? stamp(widget.controller.clock.now()),
          extra: widget.counter?.extra ?? const {},
        ),
      );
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

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.counter == null ? tr.tallyAddCounter : tr.tallyEditCounter,
    ),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('counter-name'),
              controller: name,
              autofocus: widget.counter == null,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: tr.commonName,
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('counter-step'),
                    controller: step,
                    keyboardType: _numberKeyboard,
                    decoration: InputDecoration(labelText: tr.tallyStepSize),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey('counter-unit'),
                    controller: unit,
                    maxLength: 20,
                    decoration: InputDecoration(
                      labelText: tr.tallyUnitOptional,
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error!,
                  style: TextStyle(color: danger, fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: Text(tr.commonCancel),
      ),
      FilledButton(
        onPressed: saving ? null : _save,
        child: Text(tr.commonSave),
      ),
    ],
  );
}

class _ChangeEditor extends StatefulWidget {
  const _ChangeEditor({
    required this.controller,
    required this.counter,
    required this.change,
    required this.onDeleted,
  });
  final TallyController controller;
  final Counter counter;
  final TallyChange change;
  final VoidCallback onDeleted;
  @override
  State<_ChangeEditor> createState() => _ChangeEditorState();
}

class _ChangeEditorState extends State<_ChangeEditor> {
  late final amount = TextEditingController(text: '${widget.change.amount}');
  late DateTime wall = widget.change.wall(widget.controller.clock);

  /// It can be tomorrow's where it was made.
  late final DateTime made = dayOf(wall);
  bool moved = false, saving = false;
  String? error;

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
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

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr.tallyEditChange),
    content: SingleChildScrollView(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('change-amount'),
            controller: amount,
            keyboardType: _numberKeyboard,
            decoration: InputDecoration(
              labelText: tr.tallyAmount,
              suffixText: widget.counter.unit,
            ),
          ),
          const SizedBox(height: 14),
          MomentButtons(
            wall: wall,
            today: made.isAfter(widget.controller.clock.today())
                ? made
                : widget.controller.clock.today(),
            onChanged: (next) => setState(() {
              wall = next;
              moved = true;
            }),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                error!,
                style: TextStyle(color: danger, fontSize: 13),
              ),
            ),
        ],
      ),
    ),
    actionsAlignment: MainAxisAlignment.spaceBetween,
    actions: [
      TextButton(
        onPressed: saving
            ? null
            : () => _run(() async {
                await widget.controller.removeChange(
                  widget.counter.id,
                  widget.change,
                );
                widget.onDeleted();
              }),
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
            onPressed: saving
                ? null
                : () => _run(() async {
                    final value = parseAmount(amount.text);
                    if (value.isZero) {
                      throw FormatException(tr.tallyEnterAnAmountOrDeleteThe);
                    }
                    await widget.controller.correct(
                      widget.counter.id,
                      widget.change,
                      amount: value,
                      wall: moved ? wall : null,
                    );
                  }),
            child: Text(tr.commonSave),
          ),
        ],
      ),
    ],
  );
}
