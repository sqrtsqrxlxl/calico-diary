import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../model.dart' show ActivityTag;
import '../theme.dart';
import '../tool_page.dart';
import 'desk.dart';
import 'issue.dart';
import 'rules.dart' show ukDate, ukMonths, ukWeekdays;

// The newspaper is written in English, so everything on its pages is too,
// whatever language the rest of calico is in.
const weekendTitle = 'Calico Weekend Update';

/// "21–27 December 2026", with only what differs said twice.
String issueDates(Issue issue) {
  final a = issue.monday, b = issue.sunday;
  final year = '${b.year}';
  if (a.month == b.month) {
    return '${a.day}–${b.day} ${ukMonths[b.month - 1]} $year';
  }
  return '${ukDate(a)}${a.year == b.year ? '' : ' ${a.year}'} – ${ukDate(b)} $year';
}

String _weekday(DateTime day) =>
    '${ukWeekdays[day.weekday - 1]} ${ukDate(day)}';

const _white = Color(0xffffffff), _quiet = Color(0xffd0ccd8);

/// The red of the title card, which is the same in every theme.
const _red = Color(0xfff2382d);

/// The red of words on the page.
Color get _pageRed =>
    palette.dark ? const Color(0xffff6a5e) : const Color(0xffc4271f);

const _square = RoundedRectangleBorder();

/// The plain sans-serif each system has for Chinese and Japanese, in place of
/// calico's rounded ones. Android has no names for its own and finds them
/// without.
List<String> _plainCjk([String text = '']) => [
  for (final font in cjkFonts(text))
    switch (font) {
      'Calico Rounded JP' => 'Yu Gothic UI',
      'Calico Rounded TC' => 'Microsoft JhengHei UI',
      _ => 'Microsoft YaHei UI',
    },
];

TextStyle _type(
  double size,
  FontWeight weight, {
  Color? color,
  double? height,
  double? spacing,
  String text = '',
}) => TextStyle(
  fontFamily: 'Montserrat',
  fontFamilyFallback: _plainCjk(text),
  fontSize: size,
  fontWeight: weight,
  color: color ?? ink,
  height: height,
  letterSpacing: spacing,
);

ThemeData _look(ThemeData base) {
  TextTheme set(TextTheme theme) =>
      theme.apply(fontFamily: 'Montserrat', fontFamilyFallback: _plainCjk());
  return base.copyWith(
    textTheme: set(base.textTheme),
    primaryTextTheme: set(base.primaryTextTheme),
    tooltipTheme: base.tooltipTheme.copyWith(
      decoration: BoxDecoration(color: ink),
      textStyle: _type(12, FontWeight.w500, color: paper),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(shape: _square),
    drawerTheme: base.drawerTheme.copyWith(shape: _square),
    checkboxTheme: const CheckboxThemeData(shape: _square),
    chipTheme: base.chipTheme.copyWith(
      shape: _square,
      labelStyle: _type(14, FontWeight.w700),
    ),
  );
}

/// The newspaper: one issue, and a list to choose it from. The list stands
/// beside the issue where there is room, and otherwise in a drawer.
class WeekendPage extends StatefulWidget {
  const WeekendPage({
    super.key,
    required this.desk,
    required this.sources,
    required this.onHome,
  });
  final WeekendDesk desk;
  final Sources sources;
  final VoidCallback onHome;
  @override
  State<WeekendPage> createState() => _WeekendPageState();
}

class _WeekendPageState extends State<WeekendPage> {
  WeekendDesk get desk => widget.desk;
  final _scaffold = GlobalKey<ScaffoldState>();
  final _scroll = ScrollController();
  bool opening = true;

  /// The issue chosen from the list; null is the latest.
  String? chosen;

  @override
  void initState() {
    super.initState();
    desk.addListener(_changed);
    unawaited(_open());
  }

  @override
  void dispose() {
    desk.removeListener(_changed);
    _scroll.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _open() async {
    await desk.open(widget.sources);
    if (mounted) setState(() => opening = false);
  }

  Issue? _find(String? key) =>
      desk.issues.where((issue) => issue.key == key).firstOrNull;

  void _show(String key) {
    _scaffold.currentState?.closeDrawer();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => chosen = key);
  }

  void _settings(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _WeekendSettingsSheet(desk: desk, sources: widget.sources),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: _look(Theme.of(context)),
    child: Builder(
      builder: (context) {
        final wide = MediaQuery.sizeOf(context).width >= 720;
        final listed = desk.issues.isNotEmpty || desk.unreadable.isNotEmpty;
        final issue = _find(chosen) ?? desk.issues.firstOrNull;
        final edge = wide ? 24.0 : 16.0;
        return Scaffold(
          key: _scaffold,
          backgroundColor: paper,
          drawer: wide || !listed ? null : _drawer(issue),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(edge, 20, edge, 14),
                      child: _header(context, wide),
                    ),
                    if (desk.error case final error?)
                      Padding(
                        padding: EdgeInsets.fromLTRB(edge, 0, edge, 14),
                        child: _Problem(error, onRetry: _open),
                      ),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (wide && listed)
                            Padding(
                              padding: EdgeInsets.only(left: edge),
                              child: SizedBox(width: 150, child: _side(issue)),
                            ),
                          Expanded(child: _content(issue, wide, listed, edge)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _header(BuildContext context, bool wide) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            weekendTitle,
            style: _type(wide ? 22 : 16, FontWeight.w700, spacing: -.2),
          ),
        ),
      ),
      if (desk.enabled) ...[
        const SizedBox(width: 10),
        _SquareButton(
          tooltip: 'Settings',
          icon: Icons.tune_sharp,
          onPressed: () => _settings(context),
        ),
      ],
      const SizedBox(width: 10),
      _SquareButton(
        tooltip: 'Home',
        icon: Icons.home_outlined,
        onPressed: widget.onHome,
      ),
    ],
  );

  Widget _content(Issue? issue, bool wide, bool listed, double edge) {
    if (issue == null && opening) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(wide && listed ? 28 : edge, 0, edge, 40),
      children: [
        if (!wide && listed) ...[
          _IssueBar(
            dates: issue == null ? null : issueDates(issue),
            onTap: () => _scaffold.currentState?.openDrawer(),
          ),
          const SizedBox(height: 14),
        ],
        if (issue != null || desk.enabled)
          _TitleCard(
            dates: issue == null
                ? 'First issue on ${_weekday(desk.thisWeek.next.monday)}'
                : issueDates(issue),
            note: switch (issue?.coveredFrom) {
              final from? => 'Covers from ${_weekday(from)}',
              null => null,
            },
            wide: wide,
          ),
        if (issue != null) ...[
          const SizedBox(height: 14),
          _Stories(issue: issue, find: _find, onEarlier: _show),
          const SizedBox(height: 22),
          Text(
            'For Calico Weekend Update, good night.',
            textAlign: TextAlign.center,
            style: _type(14, FontWeight.w600, color: muted),
          ),
        ],
      ],
    );
  }

  Widget _list(Issue? current, {required bool drawer}) => ListView.builder(
    padding: EdgeInsets.only(bottom: drawer ? 20 : 40),
    itemCount: desk.issues.length + desk.unreadable.length,
    itemBuilder: (context, i) {
      if (i >= desk.issues.length) {
        final key = desk.unreadable[i - desk.issues.length];
        return Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            'The issue of $key cannot be read',
            style: _type(drawer ? 14 : 12, FontWeight.w500, color: _pageRed),
          ),
        );
      }
      final issue = desk.issues[i];
      return _IssueRow(
        issue: issue,
        selected: issue.key == current?.key,
        drawer: drawer,
        onTap: () => _show(issue.key),
      );
    },
  );

  Widget _side(Issue? current) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.only(top: 2, bottom: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: ink)),
        ),
        child: Text('Issues', style: _type(12, FontWeight.w500, color: muted)),
      ),
      Expanded(child: _list(current, drawer: false)),
    ],
  );

  Widget _drawer(Issue? current) => Drawer(
    width: math.min(304, MediaQuery.sizeOf(context).width * .86),
    backgroundColor: paper,
    shape: _square,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 4, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Issues',
                      style: _type(15, FontWeight.w500, color: muted),
                    ),
                  ),
                  _SquareButton(
                    tooltip: 'Close',
                    icon: Icons.close_sharp,
                    onPressed: () => _scaffold.currentState?.closeDrawer(),
                  ),
                ],
              ),
            ),
            Expanded(child: _list(current, drawer: true)),
          ],
        ),
      ),
    ),
  );
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: sand,
      foregroundColor: ink,
      shape: _square,
      fixedSize: const Size(44, 44),
      minimumSize: const Size(44, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: Icon(icon, size: 21),
  );
}

class _Problem extends StatelessWidget {
  const _Problem(this.message, {required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Container(
    color: palette.dark ? const Color(0xff4a2530) : const Color(0xfffbeceb),
    padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: _type(
              14,
              FontWeight.w700,
              height: 1.4,
              color: palette.dark
                  ? const Color(0xffffd9d4)
                  : const Color(0xff7a2c25),
              text: message,
            ),
          ),
        ),
        const SizedBox(width: 12),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            backgroundColor: card,
            foregroundColor: ink,
            shape: _square,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            textStyle: _type(14, FontWeight.w800),
          ),
          child: const Text('Retry'),
        ),
      ],
    ),
  );
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({
    required this.issue,
    required this.selected,
    required this.drawer,
    required this.onTap,
  });
  final Issue issue;
  final bool selected, drawer;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? ink : Colors.transparent,
      child: InkWell(
        key: ValueKey('issue-${issue.key}'),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: drawer ? 48 : 44),
          alignment: Alignment.centerLeft,
          padding: drawer
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
              : const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: line)),
          ),
          child: Text(
            issueDates(issue),
            style: _type(
              drawer ? 14 : 12,
              FontWeight.w500,
              height: 1.35,
              color: selected ? paper : ink,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Where the list has no room beside the issue: which one this is, and the
/// way to the others.
class _IssueBar extends StatelessWidget {
  const _IssueBar({required this.dates, required this.onTap});
  final String? dates;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Choose an issue',
    child: Material(
      color: card,
      shape: RoundedRectangleBorder(side: BorderSide(color: line)),
      child: InkWell(
        key: const ValueKey('issue-bar'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.notes_sharp, size: 20, color: ink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Issues',
                      style: _type(12, FontWeight.w500, color: muted),
                    ),
                    if (dates != null)
                      Text(
                        dates!,
                        style: _type(14, FontWeight.w500, height: 1.3),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_sharp, size: 20, color: ink),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The black card with the name of the programme and the week it covers.
class _TitleCard extends StatelessWidget {
  const _TitleCard({required this.dates, this.note, required this.wide});
  final String dates;
  final String? note;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final side = wide ? 28.0 : 18.0, size = wide ? 88.0 : 46.0;
    TextStyle word(Color color) => _type(
      size,
      FontWeight.w700,
      color: color,
      height: 1.04,
      spacing: size * .1,
    );
    final year = RegExp(r' (\d{4})$').firstMatch(dates);
    final date = _type(17, FontWeight.w600, color: _white, height: 1.3);
    return ClipRect(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xff121015),
          image: DecorationImage(
            image: AssetImage('assets/weekend/look/title-background.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(side, 24, side, 38),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Calico',
                    style: _type(15, FontWeight.w600, color: _quiet),
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    label: 'Weekend Update',
                    child: ExcludeSemantics(
                      // Drawn like a picture, so it only ever shrinks.
                      child: MediaQuery.withNoTextScaling(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('WEEKEND', style: word(_white)),
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Text('UPDATE', style: word(_red)),
                                  Positioned.fill(
                                    child: FractionalTranslation(
                                      translation: const Offset(-.03, 0),
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: Transform.translate(
                                          offset: Offset(0, size * .2),
                                          child: Image.asset(
                                            'assets/weekend/look/marker-underline.png',
                                            height: size * .2,
                                            width: double.infinity,
                                            fit: BoxFit.fill,
                                            filterQuality: FilterQuality.medium,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(side, 15, side, 16),
              decoration: const BoxDecoration(
                color: Color(0x8c0a090c),
                border: Border(top: BorderSide(color: Color(0x47ffffff))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (year == null)
                    Text(dates, style: date)
                  else
                    Semantics(
                      label: dates,
                      excludeSemantics: true,
                      child: Wrap(
                        spacing: 16,
                        children: [
                          Text(dates.substring(0, year.start), style: date),
                          _Circled(year[1]!, date.copyWith(color: _red)),
                        ],
                      ),
                    ),
                  if (note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        note!,
                        style: _type(14, FontWeight.w500, color: _quiet),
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

class _Circled extends StatelessWidget {
  const _Circled(this.text, this.style);
  final String text;
  final TextStyle style;
  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Text(text, style: style),
      Positioned.fill(
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(1.68, 1.9, 1),
          child: Image.asset(
            'assets/weekend/look/marker-loop.png',
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    ],
  );
}

/// An issue's stories as they were published.
class _Stories extends StatelessWidget {
  const _Stories({
    required this.issue,
    required this.find,
    required this.onEarlier,
  });
  final Issue issue;
  final Issue? Function(String key) find;
  final ValueChanged<String> onEarlier;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
    decoration: BoxDecoration(
      color: card,
      border: Border.all(color: line),
    ),
    child: SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, story) in issue.stories.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: i == 0
                  ? null
                  : BoxDecoration(
                      border: Border(top: BorderSide(color: line)),
                    ),
              child: _StoryItem(
                story: story,
                lead: i == 0,
                earlier: switch (story.followUp) {
                  final key? => find(key),
                  null => null,
                },
                onEarlier: onEarlier,
              ),
            ),
        ],
      ),
    ),
  );
}

class _StoryItem extends StatelessWidget {
  const _StoryItem({
    required this.story,
    required this.lead,
    required this.earlier,
    required this.onEarlier,
  });
  final Story story;
  final bool lead;
  final Issue? earlier;
  final ValueChanged<String> onEarlier;
  @override
  Widget build(BuildContext context) {
    final (hook, punch) = splitHook(story.text);
    final size = lead ? 25.0 : 19.0;
    final (tool, drawing) = _toolOf(story.rule);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: tool,
          image: true,
          child: Container(
            width: 48,
            height: 48,
            color: ink,
            alignment: Alignment.center,
            child: CustomPaint(
              size: const Size.square(24),
              painter: _ToolMark(drawing, card),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    for (final (part, strong) in emphasise(hook))
                      TextSpan(
                        text: part,
                        style: strong
                            ? TextStyle(
                                fontSize: size * 1.3,
                                fontWeight: FontWeight.w800,
                                color: _pageRed,
                              )
                            : null,
                      ),
                  ],
                ),
                style: _type(
                  size,
                  FontWeight.w600,
                  height: 1.3,
                  spacing: size * -.01,
                  text: hook,
                ),
              ),
              if (punch.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    punch,
                    style: _type(
                      14,
                      FontWeight.w500,
                      height: 1.55,
                      color: muted,
                      text: punch,
                    ),
                  ),
                ),
              if (earlier case final issue?)
                TextButton(
                  onPressed: () => onEarlier(issue.key),
                  style: TextButton.styleFrom(
                    foregroundColor: _pageRed,
                    shape: _square,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    alignment: Alignment.centerLeft,
                    textStyle: _type(13.5, FontWeight.w700, height: 1.35),
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: 'Our earlier report, ${issueDates(issue)}\u00a0',
                      children: const [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(Icons.arrow_forward_sharp, size: 16),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Which characters of [text] are inside quotation marks: names and lines
/// somebody typed, where a full stop ends nothing and a number is only part of
/// the name.
List<bool> _quoted(String text) {
  final inside = List.filled(text.length, false);
  var depth = 0;
  for (var i = 0; i < text.length; i++) {
    if (text[i] == '“') depth++;
    inside[i] = depth > 0;
    if (text[i] == '”') depth--;
    if (depth < 0) break;
  }
  if (depth == 0) return inside;
  // A saved line printed word for word can hold a stray mark of its own. Then
  // everything from the first to the last counts as quoted.
  final from = text.indexOf('“'), to = text.lastIndexOf('”');
  return [
    for (var i = 0; i < text.length; i++) from >= 0 && i >= from && i <= to,
  ];
}

/// The first sentence of [text], which is printed large, and what follows it.
/// One word, such as "Correction.", takes the next sentence with it.
(String, String) splitHook(String text) {
  final quoted = _quoted(text);
  for (var i = 0; i < text.length - 1; i++) {
    if (!quoted[i] &&
        '.?!…'.contains(text[i]) &&
        text[i + 1] == ' ' &&
        text.substring(0, i).contains(' ')) {
      return (text.substring(0, i + 1), text.substring(i + 2));
    }
  }
  return (text, '');
}

/// A time of day or a date, which stay as they are, or else a figure.
final _figure = RegExp(
  '\\d{1,2}:\\d{2}|\\d{1,2} (?:${ukMonths.join('|')})'
  '|((?:(?<=^|\\s)[-−+])?\\d+(?:[.,]\\d+)*|\\b(?:three|twelve) times\\b)',
);

/// [hook] in pieces, with whether each is a figure to print in red.
List<(String, bool)> emphasise(String hook) {
  final quoted = _quoted(hook);
  final parts = <(String, bool)>[];
  var end = 0;
  for (final match in _figure.allMatches(hook)) {
    if (match[1] == null || quoted[match.start]) continue;
    if (match.start > end) parts.add((hook.substring(end, match.start), false));
    parts.add((match[1]!, true));
    end = match.end;
  }
  if (end < hook.length) parts.add((hook.substring(end), false));
  return parts;
}

(String, void Function(Path)) _toolOf(String rule) => switch (rule) {
  _ when rule.startsWith('task_') => ('Plain Tasks', _tick),
  _ when rule.startsWith('media_') => ('MochaList', _cup),
  _ when rule.startsWith('tag_') || rule.startsWith('sleep_') => (
    'Kronoblok',
    _blocks,
  ),
  _ when rule.startsWith('tally_') => ('Tally', _plusMinus),
  _ when rule.startsWith('meigen_') => ('Meigen', _marks),
  _ when rule.startsWith('quiet') => ('News desk', _moon),
  _ => ('Daymark', _calendar),
};

void _tick(Path p) => p
  ..moveTo(5, 12.5)
  ..lineTo(9.5, 17)
  ..lineTo(19, 7.5);
void _cup(Path p) => p
  ..moveTo(5, 8)
  ..lineTo(16, 8)
  ..lineTo(16, 14)
  ..arcToPoint(const Offset(12, 18), radius: const Radius.circular(4))
  ..lineTo(9, 18)
  ..arcToPoint(const Offset(5, 14), radius: const Radius.circular(4))
  ..close()
  ..moveTo(16, 10)
  ..lineTo(17.5, 10)
  ..arcToPoint(const Offset(17.5, 15), radius: const Radius.circular(2.5))
  ..lineTo(16, 15)
  ..moveTo(5, 21)
  ..lineTo(16, 21);
void _blocks(Path p) {
  for (final x in const [5.0, 14.0]) {
    for (final y in const [5.0, 14.0]) {
      p.addRect(Rect.fromLTWH(x, y, 5, 5));
    }
  }
}

void _plusMinus(Path p) => p
  ..moveTo(5, 8)
  ..lineTo(11, 8)
  ..moveTo(8, 5)
  ..lineTo(8, 11)
  ..moveTo(13, 17)
  ..lineTo(19, 17)
  ..moveTo(18, 6)
  ..lineTo(6, 18);
void _calendar(Path p) => p
  ..addRect(const Rect.fromLTWH(5, 7, 14, 12))
  ..moveTo(5, 11)
  ..lineTo(19, 11)
  ..moveTo(9, 4)
  ..lineTo(9, 8)
  ..moveTo(15, 4)
  ..lineTo(15, 8);
void _marks(Path p) {
  for (final x in const [6.0, 14.0]) {
    p
      ..moveTo(x, 15)
      ..cubicTo(x + 2, 15, x + 3, 13.5, x + 3, 11.5)
      ..lineTo(x + 3, 8)
      ..lineTo(x - 1, 8)
      ..lineTo(x - 1, 12)
      ..lineTo(x + 1, 12);
  }
}

void _moon(Path p) => p
  ..moveTo(19, 14.5)
  ..arcToPoint(const Offset(9.5, 5), radius: const Radius.circular(7.5))
  ..arcToPoint(
    const Offset(19, 14.5),
    radius: const Radius.circular(7.5),
    largeArc: true,
    clockwise: false,
  )
  ..close();

/// A tool's sign, drawn on a square of 24.
class _ToolMark extends CustomPainter {
  const _ToolMark(this.draw, this.color);
  final void Function(Path) draw;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    draw(path);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ToolMark old) => old.draw != draw || old.color != color;
}

class _WeekendSettingsSheet extends StatefulWidget {
  const _WeekendSettingsSheet({required this.desk, required this.sources});
  final WeekendDesk desk;
  final Sources sources;
  @override
  State<_WeekendSettingsSheet> createState() => _WeekendSettingsSheetState();
}

class _WeekendSettingsSheetState extends State<_WeekendSettingsSheet> {
  List<ActivityTag> tags = const [];

  @override
  void initState() {
    super.initState();
    unawaited(
      widget.desk
          .tags(widget.sources)
          .then((found) {
            if (mounted) setState(() => tags = found);
          })
          // The page itself says when a file cannot be read.
          .catchError((Object _) {}),
    );
  }

  Future<void> _change(Future<void> Function() action) async {
    await attempt(context, action);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.desk.settings!;
    final byId = {for (final tag in tags) tag.id: tag};
    final sleep = settings.sleepIn(byId);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CheckboxListTile(
              contentPadding: const EdgeInsets.only(left: 4),
              title: Text('Print lines from Meigen', style: FieldLabel.style),
              value: settings.quotes,
              onChanged: (on) => _change(() => widget.desk.allowQuotes(on!)),
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 18),
              const FieldLabel('Kronoblok tag for sleep'),
              ChoiceRow<String>(
                options: {
                  '': 'None',
                  for (final tag in tags)
                    if (!tag.archived || tag.id == sleep) tag.id: tag.name,
                },
                value: sleep ?? '',
                onChanged: (id) => _change(() => widget.desk.chooseSleep(id)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
