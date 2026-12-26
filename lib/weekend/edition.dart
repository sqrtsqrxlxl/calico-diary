import '../calendar.dart';
import 'identity.dart' show nameId;
import 'issue.dart';
import 'pack.dart';
import 'rules.dart';
import 'scoring.dart';

/// Says why something was left out. It is given rules and IDs, never names or
/// anything a person wrote.
typedef Trace = void Function(String rule, String subject, String outcome);

/// The line to print for [cut]: among those that fit, one of the least
/// recently printed, picked the same way wherever this is worked out.
(Variant, String)? _word(
  CopyPack pack,
  Cut cut,
  Archive archive,
  String issue,
  String subject,
) {
  final options = [
    for (final variant in pack.sets[cut.set]!)
      if (suits(variant, cut.fields)) variant,
  ];
  final never = DateTime.utc(0);
  DateTime last(Variant v) => archive.printed[v.id] ?? never;
  options.sort((a, b) {
    final order = last(a).compareTo(last(b));
    return order != 0
        ? order
        : nameId(
            '$issue $subject ${a.id}',
          ).compareTo(nameId('$issue $subject ${b.id}'));
  });
  for (final variant in options) {
    final text = fill(variant.text, cut.fields);
    if (text != null) return (variant, text);
  }
  return null;
}

/// The best way to tell each observation, and the one that may run long.
List<Scored> chooseCuts(Iterable<List<Scored>> observations) {
  final short = <Scored>[];
  (double, int, Scored)? feature;
  for (final cuts in observations) {
    if (cuts.isEmpty) continue;
    short.add(cuts.first);
    if (cuts.length < 2 ||
        cuts.last.total < passMark ||
        !earnsLength(cuts.first.total, cuts.last.total)) {
      continue;
    }
    final gain = cuts.last.total - cuts.first.total;
    if (feature == null ||
        gain > feature.$1 ||
        (gain == feature.$1 && _order(cuts.last, feature.$3) < 0)) {
      feature = (gain, short.length - 1, cuts.last);
    }
  }
  if (feature != null) short[feature.$2] = feature.$3;
  return short..sort(_order);
}

int _order(Scored a, Scored b) {
  var order = b.total.compareTo(a.total);
  if (order == 0) order = a.observation.rule.compareTo(b.observation.rule);
  if (order == 0) {
    order = a.observation.subject.compareTo(b.observation.subject);
  }
  return order == 0
      ? a.observation.evidence.compareTo(b.observation.evidence)
      : order;
}

/// Writes the issue for one closed week. The same facts, archive and pack give
/// the same stories on any device.
Issue writeIssue(
  Facts facts,
  CopyPack pack,
  DateTime publishedAt, {
  Trace? trace,
}) {
  final monday = facts.week.monday, archive = facts.archive;
  final key = monday.toIso8601String().substring(0, 10);
  final measures = <String, double?>{};
  final observations = <Observation>[];
  for (final MapEntry(key: name, value: rule) in rules.entries) {
    final (:found, :measure) = rule(facts);
    // A week that was only partly covered is no yardstick for a whole one.
    measures[name] = facts.partial ? null : measure;
    observations.addAll(found);
  }

  Story? tell(Scored scored) {
    final o = scored.observation;
    final worded = _word(pack, scored.cut, archive, key, o.subject);
    if (worded == null) return null;
    return Story(
      rule: o.rule,
      subject: o.subject,
      cut: scored.cut.set,
      variant: worded.$1.id,
      text: worded.$2,
      evidence: o.evidence,
      figures: o.figures,
      score: scored.total,
      followUp: o.followUp,
    );
  }

  final ranked = chooseCuts([
    for (final o in observations)
      () {
        final cuts = score(o, archive, monday);
        if (cuts.isEmpty) trace?.call(o.rule, o.subject, 'unchanged');
        return cuts;
      }(),
  ]);
  final stories = <Story>[];
  final used = <String>{};
  var followedUp = false;
  for (final scored in ranked) {
    final o = scored.observation;
    final String outcome;
    if (scored.total < passMark) {
      outcome = 'below the mark';
    } else if (stories.length == mostStories) {
      outcome = 'no room';
    } else if (o.incidents.any(used.contains)) {
      outcome = 'same incident';
    } else if (o.followUp != null && followedUp) {
      outcome = 'second follow-up';
    } else if (tell(scored) case final story?) {
      stories.add(story);
      used.addAll(o.incidents);
      followedUp |= o.followUp != null;
      outcome = 'printed';
    } else {
      outcome = 'no line fits';
    }
    trace?.call(o.rule, o.subject, outcome);
  }

  if (stories.isEmpty) {
    if (_fourthQuietWeek(facts)) {
      final quiet = Observation(
        rule: 'quiet_four',
        subject: 'quiet',
        x: 1,
        cap: 1,
        contrast: Contrast.milestone,
        evidence: key,
        incidents: const {},
      );
      final scored = score(quiet, archive, monday);
      if (scored.isNotEmpty && scored.single.total >= passMark) {
        stories.addAll([?tell(scored.single)]);
      }
    }
    if (stories.isEmpty) {
      final (variant, text) = _word(
        pack,
        const Cut('quiet', 0, {}),
        archive,
        key,
        'quiet',
      )!;
      stories.add(
        Story(
          rule: 'quiet',
          subject: 'quiet',
          cut: 'quiet',
          variant: variant.id,
          text: text,
          evidence: key,
        ),
      );
    }
  }
  return Issue(
    monday: monday,
    zone: facts.week.zone.name,
    publishedAt: publishedAt,
    coveredFrom: facts.partial ? facts.week.zone.day(facts.coveredFrom) : null,
    observed: facts.observed,
    stories: stories,
    measures: measures,
    qualified: [
      for (final o in observations)
        (rule: o.rule, subject: o.subject, evidence: o.evidence),
    ],
  );
}

/// Whether this makes exactly four whole weeks on record without a story.
bool _fourthQuietWeek(Facts facts) {
  if (!facts.observed) return false;
  bool quiet(int weeksBack) {
    final issue = facts.archive.at(addDays(facts.week.monday, -7 * weeksBack));
    return issue != null && issue.observed && issue.ordinary == 0;
  }

  return quiet(1) && quiet(2) && quiet(3) && !quiet(4);
}
