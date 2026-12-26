import 'dart:convert';

import '../calendar.dart';
import '../model.dart' show dayKey;
import 'events.dart' show fullStamp;

Map<String, dynamic> _map(Object? value) =>
    Map<String, dynamic>.from(value as Map);

/// One printed item, with what it was printed from.
class Story {
  const Story({
    required this.rule,
    required this.subject,
    required this.cut,
    required this.variant,
    required this.text,
    required this.evidence,
    this.figures = const {},
    this.score = 0,
    this.followUp,
    this.claims = const [],
  });
  final String rule, subject;

  /// Which set of lines it came from, and which line.
  final String cut, variant;

  /// Exactly what was printed. Nothing later rewrites it.
  final String text;

  /// The same facts give the same evidence; it holds no private text.
  final String evidence;
  final Map<String, Object?> figures;
  final double score;

  /// The issue this follows up.
  final String? followUp;

  /// What a later issue may follow up: `done` for a task reported finished,
  /// `gap` for a time since the last record, with that record's instant.
  final List<Map<String, Object?>> claims;

  Map<String, Object?> toJson() => {
    'rule': rule,
    'subject': subject,
    'cut': cut,
    'variant': variant,
    'text': text,
    'evidence': evidence,
    'figures': figures,
    'score': score,
    if (followUp != null) 'followUp': followUp,
    if (claims.isNotEmpty) 'claims': claims,
  };
  factory Story.fromJson(Map<String, dynamic> value) => Story(
    rule: value['rule'] as String,
    subject: value['subject'] as String,
    cut: value['cut'] as String,
    variant: value['variant'] as String,
    text: value['text'] as String,
    evidence: value['evidence'] as String,
    figures: _map(value['figures']),
    score: (value['score'] as num).toDouble(),
    followUp: value['followUp'] as String?,
    claims: [for (final claim in value['claims'] as List? ?? []) _map(claim)],
  );
}

/// A rule that was met this week, printed or not.
typedef Qualified = ({String rule, String subject, String evidence});

class Issue {
  const Issue({
    required this.monday,
    required this.zone,
    required this.publishedAt,
    required this.stories,
    required this.observed,
    this.coveredFrom,
    this.measures = const {},
    this.qualified = const [],
  });

  /// The first day; an issue always runs to the Sunday after it.
  final DateTime monday;
  final String zone;
  final DateTime publishedAt;

  /// The day coverage began, in a first week that was already under way.
  final DateTime? coveredFrom;
  final List<Story> stories;

  /// Whether the whole week was on record, so that no news means no news.
  final bool observed;

  /// Each rule's largest figure this week, for later weeks to compare with.
  /// Null where the week cannot be compared.
  final Map<String, double?> measures;
  final List<Qualified> qualified;

  String get key => dayKey(monday);
  DateTime get sunday => addDays(monday, 6);

  /// Stories about the diary, rather than about there being none.
  int get ordinary => stories.where((s) => !s.rule.startsWith('quiet')).length;

  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert({
        'schema': 1,
        'app': 'weekend_update_issue',
        'week': key,
        'from': key,
        'to': dayKey(sunday),
        'zone': zone,
        if (coveredFrom != null) 'coveredFrom': dayKey(coveredFrom!),
        'publishedAtUtc': fullStamp(publishedAt),
        'locale': 'en-GB',
        'observed': observed,
        'stories': stories,
        'measures': measures,
        'qualified': [
          for (final q in qualified) {'rule': q.rule, 'subject': q.subject, 'evidence': q.evidence},
        ],
      })}\n';

  factory Issue.decode(String source) {
    try {
      final value = _map(jsonDecode(source));
      if (value['schema'] != 1 || value['app'] != 'weekend_update_issue') {
        throw const FormatException();
      }
      final monday = parseDay(value['week'] as String);
      if (monday.weekday != DateTime.monday) throw const FormatException();
      return Issue(
        monday: monday,
        zone: value['zone'] as String,
        publishedAt: DateTime.parse(value['publishedAtUtc'] as String),
        coveredFrom: value['coveredFrom'] == null
            ? null
            : parseDay(value['coveredFrom'] as String),
        observed: value['observed'] as bool,
        stories: [
          for (final story in value['stories'] as List)
            Story.fromJson(_map(story)),
        ],
        measures: {
          for (final entry in _map(value['measures']).entries)
            entry.key: (entry.value as num?)?.toDouble(),
        },
        qualified: [
          for (final q in value['qualified'] as List)
            (
              rule: q['rule'] as String,
              subject: q['subject'] as String,
              evidence: q['evidence'] as String,
            ),
        ],
      );
    } catch (_) {
      throw const FormatException('This issue cannot be read.');
    }
  }

  /// The one to keep of two copies of an issue from different devices: the
  /// first published. The choice does not depend on the order.
  static Issue first(Issue a, Issue b) {
    final order = a.publishedAt.compareTo(b.publishedAt);
    if (order != 0) return order < 0 ? a : b;
    return a.encode().compareTo(b.encode()) <= 0 ? a : b;
  }
}
