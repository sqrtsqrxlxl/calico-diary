import 'dart:math';

import '../calendar.dart';
import 'issue.dart';

/// What a rule's stronger predicate is worth to it.
enum Contrast { always, never, milestone }

/// One way to tell an observation: which set of lines, and how far the lines
/// use the contrary fact.
class Cut {
  const Cut(this.set, this.contrast, this.fields);
  final String set;

  /// R, from 0 to 1.
  final double contrast;
  final Map<String, String> fields;
}

/// One thing a rule noticed, already past its entry predicate.
class Observation {
  Observation({
    required this.rule,
    required this.subject,
    required this.x,
    required this.cap,
    required this.contrast,
    required this.evidence,
    required this.incidents,
    Map<String, String> fields = const {},
    this.figures = const {},
    this.reliability = 1,
    this.followUp,
    List<Cut>? cuts,
  }) : cuts =
           cuts ??
           [
             Cut(rule, switch (contrast) {
               Contrast.always => 1,
               Contrast.never => .5,
               Contrast.milestone => 0,
             }, fields),
           ];
  final String rule, subject, evidence;
  final double x, cap, reliability;
  final Contrast contrast;

  /// The records it rests on. Two stories that share one are one incident.
  final Set<String> incidents;
  final Map<String, Object?> figures;
  final String? followUp;

  /// The shortest first, then at most one longer one.
  final List<Cut> cuts;
}

const passMark = 35.0;
const longerGain = 8.0;
const mostStories = 5;

double magnitude(double x, double cap) => (x / cap).clamp(0.0, 1.0);

/// Whether the longer telling earns its length. The hair's breadth is for
/// sums that come to 8 in all but the last binary digit.
bool earnsLength(double short, double long) =>
    long - short >= longerGain - 1e-9;

double editorial({
  required double s,
  required double m,
  required double r,
  required double h,
  required double c,
  required double n,
}) => (25 * m + 25 * r + 30 * s + 20 * h) * c * (.25 + .75 * n);

/// How rare [x] is among the [earlier] weeks' largest figures. Nothing under
/// eight weeks. This is not a chance of anything.
double surprise(double x, List<double> earlier) {
  if (earlier.length < 8) return 0;
  final recent = earlier.length > 52
      ? earlier.sublist(earlier.length - 52)
      : earlier;
  final as = recent.where((was) => was >= x).length;
  final p = (1 + as) / (1 + recent.length);
  return min(1, -(log(p) / ln10) / 3);
}

double freshness(int? daysSince) =>
    daysSince == null ? 1 : 1 - exp(-daysSince / 14);

/// The score of one cut, with everything that went into it.
class Scored {
  const Scored(this.observation, this.cut, this.parts, this.total);
  final Observation observation;
  final Cut cut;
  final ({double m, double r, double s, double h, double c, double n}) parts;
  final double total;
}

/// The issues already out, as the scoring sees them.
class Archive {
  Archive(Iterable<Issue> issues)
    : issues = issues.toList()..sort((a, b) => a.monday.compareTo(b.monday));

  /// Oldest first.
  final List<Issue> issues;

  Archive before(DateTime monday) =>
      Archive(issues.where((issue) => issue.monday.isBefore(monday)));

  List<double> measures(String rule) => [
    for (final issue in issues) ?issue.measures[rule],
  ];

  Iterable<(Issue, Story)> get stories sync* {
    for (final issue in issues.reversed) {
      for (final story in issue.stories) {
        yield (issue, story);
      }
    }
  }

  (Issue, Story)? last(String rule, String subject) => stories
      .where((e) => e.$2.rule == rule && e.$2.subject == subject)
      .firstOrNull;

  /// The Monday of the issue that last printed each line.
  late final Map<String, DateTime> printed = {
    for (final issue in issues)
      for (final story in issue.stories) story.variant: issue.monday,
  };

  Issue? at(DateTime monday) =>
      issues.where((issue) => issue.monday == monday).firstOrNull;

  /// Whether the two weeks before [monday] met the same rule for the same
  /// subject, each on evidence of its own.
  bool persists(Observation now, DateTime monday) {
    final evidence = {now.evidence};
    for (final back in const [7, 14]) {
      final match = at(addDays(monday, -back))?.qualified
          .where((q) => q.rule == now.rule && q.subject == now.subject)
          .firstOrNull;
      if (match == null || !evidence.add(match.evidence)) return false;
    }
    return true;
  }
}

/// Every cut of [observation] scored for the week of [monday], or nothing
/// when the same facts were already printed.
List<Scored> score(Observation observation, Archive archive, DateTime monday) {
  final last = archive.last(observation.rule, observation.subject);
  if (last != null && last.$2.evidence == observation.evidence) return const [];
  final x = observation.x, earlier = archive.measures(observation.rule);
  final s = surprise(x, earlier);
  final follows = observation.followUp != null;
  final h =
      follows ||
          observation.contrast == Contrast.milestone ||
          (earlier.length >= 8 && earlier.every((was) => x > was))
      ? 1.0
      : archive.persists(observation, monday)
      ? .5
      : 0.0;
  final n = follows
      ? 1.0
      : freshness(last == null ? null : daysBetween(last.$1.monday, monday));
  final m = magnitude(x, observation.cap), c = observation.reliability;
  return [
    for (final cut in observation.cuts)
      Scored(observation, cut, (
        m: m,
        r: cut.contrast,
        s: s,
        h: h,
        c: c,
        n: n,
      ), editorial(s: s, m: m, r: cut.contrast, h: h, c: c, n: n)),
  ];
}
