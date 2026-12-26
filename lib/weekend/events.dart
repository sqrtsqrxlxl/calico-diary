import 'dart:convert';

const plainTasks = 'PlainTasks', mochaList = 'MochaList';

const _bare = {
  plainTasks: {
    'Created',
    'Completed',
    'Reopened',
    'Moved',
    'Renamed',
    'Deleted',
  },
  mochaList: {'Moved', 'Renamed', 'Deleted'},
};
const _valued = {
  plainTasks: {'PriorityChanged', 'Rescheduled'},
  mochaList: {'Created', 'RatingChanged', 'StatusChanged'},
};

/// UTC with all six digits of the microsecond.
String fullStamp(DateTime at) {
  final utc = at.toUtc().toIso8601String();
  return utc.contains(RegExp(r'\.\d{6}Z$'))
      ? utc
      : utc.replaceFirst('Z', '000Z');
}

/// One thing that happened to one task or title. No names, no old values.
class WeekendEvent {
  WeekendEvent._(this.app, this.id, this.action, this.atUtc, this.value)
    : at = DateTime.parse(atUtc);

  factory WeekendEvent(
    String app,
    String id,
    String action,
    DateTime at, [
    Object? value,
  ]) => WeekendEvent._(app, id, action, fullStamp(at), value);

  final String app, id, action;

  /// As it was written, so no digit is ever lost.
  final String atUtc;
  final DateTime at;
  final Object? value;
  bool get hasValue => _valued[app]!.contains(action);

  /// What makes two records the same one: every field, with the instant's
  /// trailing zeros aside.
  late final String tuple = jsonEncode([
    app,
    id,
    action,
    atUtc
        .replaceFirst('Z', '')
        .replaceFirst(RegExp(r'\.0+$'), '')
        .replaceFirstMapped(RegExp(r'(\.\d*?)0+$'), (m) => m[1]!),
    hasValue,
    // 4 and 4.0 are one rating.
    value is num ? (value as num).toDouble() : value,
  ]);

  Map<String, Object?> toJson() => {
    'app': app,
    'id': id,
    'action': action,
    'atUtc': atUtc,
    if (hasValue) 'value': value,
  };

  factory WeekendEvent.fromJson(Object? row) {
    if (row is! Map) throw const FormatException('Invalid event');
    final app = row['app'], id = row['id'], action = row['action'];
    final at = row['atUtc'], value = row['value'];
    final valued = _valued[app]?.contains(action) ?? false;
    if (app is! String ||
        id is! String ||
        id.isEmpty ||
        action is! String ||
        at is! String ||
        !RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d+)?Z$').hasMatch(at) ||
        DateTime.tryParse(at) == null ||
        !(valued || (_bare[app]?.contains(action) ?? false)) ||
        row.containsKey('value') != valued ||
        row.length != (valued ? 5 : 4) ||
        !switch (action) {
          'PriorityChanged' => value is int && value >= 0,
          'Rescheduled' =>
            value == null ||
                (value is String && (DateTime.tryParse(value)?.isUtc ?? false)),
          'RatingChanged' => value == null || value is num,
          'Created' || 'StatusChanged' when valued => value is String,
          _ => true,
        }) {
      throw const FormatException('Invalid event');
    }
    return WeekendEvent._(app, id, action, at, value);
  }

  static int compare(WeekendEvent a, WeekendEvent b) {
    final order = a.at.compareTo(b.at);
    return order != 0 ? order : a.tuple.compareTo(b.tuple);
  }
}

List<WeekendEvent> decodeEvents(String source) {
  final rows = jsonDecode(
    source.startsWith('\uFEFF') ? source.substring(1) : source,
  );
  if (rows is! List) throw const FormatException('Invalid event file');
  return [for (final row in rows) WeekendEvent.fromJson(row)];
}

/// One event to a line, so the file reads well and syncs in small pieces.
String encodeEvents(List<WeekendEvent> events) => events.isEmpty
    ? '[]\n'
    : '[\n${events.map((e) => '  ${jsonEncode(e)}').join(',\n')}\n]\n';

/// Every record in any replica, as many times as the replica that has it most
/// often. The order of the replicas makes no difference.
List<WeekendEvent> mergeEvents(Iterable<List<WeekendEvent>> replicas) {
  final kept = <String, List<WeekendEvent>>{};
  for (final replica in replicas) {
    final here = <String, List<WeekendEvent>>{};
    for (final event in replica) {
      (here[event.tuple] ??= []).add(event);
    }
    for (final entry in here.entries) {
      if (entry.value.length > (kept[entry.key]?.length ?? 0)) {
        kept[entry.key] = entry.value;
      }
    }
  }
  return kept.values.expand((same) => same).toList()
    ..sort(WeekendEvent.compare);
}

/// The month file an event belongs in, by UTC.
String shardOf(DateTime at) => at.toUtc().toIso8601String().substring(0, 7);
