import 'dart:async';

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

/// The newspaper: the latest issue, then the earlier ones.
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
  bool opening = true;

  @override
  void initState() {
    super.initState();
    desk.addListener(_changed);
    unawaited(_open());
  }

  @override
  void dispose() {
    desk.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _open() async {
    await desk.open(widget.sources);
    if (mounted) setState(() => opening = false);
  }

  void _show(Issue issue) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ToolScaffold(
          title: weekendTitle,
          maxWidth: 640,
          fitTitle: true,
          onBack: () => Navigator.pop(context),
          onHome: () {
            Navigator.pop(context);
            widget.onHome();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 4, 0, 32),
            children: [_IssuePaper(issue: issue, onEarlier: _showKey)],
          ),
        ),
      ),
    );
  }

  void _showKey(String key) {
    final issue = desk.issues.where((issue) => issue.key == key).firstOrNull;
    if (issue != null) _show(issue);
  }

  @override
  Widget build(BuildContext context) {
    final issues = desk.issues;
    return ToolScaffold(
      title: weekendTitle,
      maxWidth: 640,
      onHome: widget.onHome,
      error: desk.error,
      onRetry: _open,
      actions: [
        if (desk.enabled)
          PebbleButton(
            tooltip: 'Settings',
            icon: Icons.tune_rounded,
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) =>
                  _WeekendSettingsSheet(desk: desk, sources: widget.sources),
            ),
          ),
      ],
      child: issues.isEmpty && desk.unreadable.isEmpty
          ? opening
                ? const Center(child: CircularProgressIndicator())
                : desk.enabled
                ? EmptyState(
                    icon: Icons.newspaper_rounded,
                    title:
                        'The first issue comes out on '
                        '${_weekday(desk.thisWeek.next.monday)}',
                  )
                : const SizedBox()
          : ListView(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 32),
              children: [
                if (issues.isNotEmpty)
                  _IssuePaper(issue: issues.first, onEarlier: _showKey),
                if (issues.length > 1 || desk.unreadable.isNotEmpty)
                  const SectionLabel('Earlier issues'),
                for (final issue in issues.skip(1))
                  _IssueRow(issue: issue, onTap: () => _show(issue)),
                for (final key in desk.unreadable)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text('The issue of $key cannot be read'),
                    titleTextStyle: TextStyle(fontSize: 15, color: danger),
                  ),
              ],
            ),
    );
  }
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({required this.issue, required this.onTap});
  final Issue issue;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    key: ValueKey('issue-${issue.key}'),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    title: Text(
      issueDates(issue),
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink),
    ),
    trailing: Icon(Icons.chevron_right_rounded, color: muted),
    onTap: onTap,
  );
}

/// One issue as it was published: its dates, then its stories, with the lead
/// larger than the rest.
class _IssuePaper extends StatelessWidget {
  const _IssuePaper({required this.issue, required this.onEarlier});
  final Issue issue;
  final ValueChanged<String> onEarlier;
  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
    child: SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            issueDates(issue),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          if (issue.coveredFrom case final from?)
            Text(
              'Covers ${_weekday(from)} onwards',
              style: TextStyle(fontSize: 13.5, height: 1.5, color: muted),
            ),
          for (final (i, story) in issue.stories.indexed) ...[
            if (i == 0)
              const SizedBox(height: 14)
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Divider(height: 1, color: sandDeep),
              ),
            if (i == 0)
              _Lead(story.text)
            else
              Text(story.text, style: _Lead.rest),
            if (story.followUp case final key?)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => onEarlier(key),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Our earlier report'),
                ),
              ),
          ],
        ],
      ),
    ),
  );
}

/// The first sentence of [text] and what follows it. A full stop inside a
/// quoted name ends nothing.
(String, String) splitLead(String text) {
  var depth = 0;
  for (var i = 0; i < text.length - 1; i++) {
    final mark = text[i];
    if (mark == '“') depth++;
    if (mark == '”') depth--;
    if (depth == 0 && '.?!…'.contains(mark) && text[i + 1] == ' ') {
      return (text.substring(0, i + 1), text.substring(i + 2));
    }
  }
  return (text, '');
}

/// The lead story, with its first sentence as the headline.
class _Lead extends StatelessWidget {
  const _Lead(this.text);
  final String text;
  static TextStyle get rest => TextStyle(fontSize: 16, height: 1.5, color: ink);
  @override
  Widget build(BuildContext context) {
    final (headline, more) = splitLead(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          headline,
          style: TextStyle(
            fontSize: 24,
            height: 1.3,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: ink,
          ),
        ),
        if (more.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(more, style: rest),
        ],
      ],
    );
  }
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
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              contentPadding: const EdgeInsets.only(left: 4),
              title: Text('Print lines from Meigen', style: FieldLabel.style),
              value: settings.quotes,
              onChanged: (on) => _change(() => widget.desk.allowQuotes(on)),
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
