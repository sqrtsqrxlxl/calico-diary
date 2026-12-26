import 'dart:convert';
import '../../calendar.dart';
import '../../model.dart' show newId;
import 'decimal.dart';
import '../../l10n/l10n.dart';

/// One signed change to a counter.
class TallyChange {
  const TallyChange({
    required this.id,
    required this.at,
    required this.amount,
    this.offset,
    this.extra = const {},
  });
  final String id;
  final DateTime at;
  final Decimal amount;

  /// How many minutes ahead of UTC the clocks were where it was made, so that
  /// it stays on its day after a journey. Older changes have none
  /// and are read by the clock here.
  final int? offset;
  final Map<String, dynamic> extra;

  /// The time on the wall where it was made.
  DateTime wall(LocalClock clock) => offset == null
      ? clock.local(at)
      : at.toUtc().add(Duration(minutes: offset!));

  Map<String, dynamic> toJson() => {
    ...extra,
    'id': id,
    'at': stamp(at),
    'amount': '$amount',
    'offset': ?offset,
  };
  factory TallyChange.fromJson(Map<String, dynamic> value) => TallyChange(
    id: value['id'] as String,
    at: parseStamp(value['at']),
    amount: _decimal(value['amount']),
    offset: _offset(value['offset']),
    extra: value,
  );
}

/// Amounts are written as text to stay exact, but a hand-typed number is fine.
Decimal _decimal(Object? value) => value is String || value is num
    ? Decimal.parse('$value')
    : throw FormatException(tr.tallyInvalidAmount);

/// Anything that is not a real offset is ignored rather than losing the file.
int? _offset(Object? value) =>
    value is int && value.abs() <= 24 * 60 ? value : null;

enum TallyPeriod {
  day,
  week,
  month;

  /// The first day of the period that [day] falls in. [weekStart] is 1 for
  /// Monday to 7 for Sunday.
  DateTime start(DateTime day, int weekStart) => switch (this) {
    TallyPeriod.day => day,
    TallyPeriod.week => addDays(day, -((day.weekday - weekStart) % 7)),
    TallyPeriod.month => DateTime.utc(day.year, day.month),
  };
}

class Counter {
  const Counter({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.step,
    this.unit = '',
    this.changes = const [],
    this.extra = const {},
  });
  final String id, name, unit, createdAt;

  /// What one tap adds or takes away from now on.
  final Decimal step;
  final List<TallyChange> changes;
  final Map<String, dynamic> extra;

  /// Always the sum of the saved changes; there is no separate total to drift.
  Decimal get total =>
      changes.fold(Decimal.zero, (sum, change) => sum + change.amount);

  /// What changed in each period, by the period's first day.
  Map<DateTime, Decimal> sums(
    TallyPeriod period,
    LocalClock clock, {
    int weekStart = DateTime.monday,
  }) {
    final result = <DateTime, Decimal>{};
    for (final change in changes) {
      final start = period.start(dayOf(change.wall(clock)), weekStart);
      result[start] = (result[start] ?? Decimal.zero) + change.amount;
    }
    return result;
  }

  /// The net change in the period today falls in.
  Decimal current(
    TallyPeriod period,
    LocalClock clock, {
    int weekStart = DateTime.monday,
  }) =>
      sums(period, clock, weekStart: weekStart)[period.start(
        clock.today(),
        weekStart,
      )] ??
      Decimal.zero;

  /// An amount with the unit as the person wrote it: "3 pint".
  String measure(String amount) =>
      unit.isEmpty ? amount : tr.tallyMeasure(amount: amount, unit: unit);

  Counter copyWith({List<TallyChange>? changes}) => Counter(
    id: id,
    name: name,
    createdAt: createdAt,
    step: step,
    unit: unit,
    changes: changes ?? this.changes,
    extra: extra,
  );

  Map<String, dynamic> toJson() => {
    ...extra,
    'id': id,
    'name': name,
    'unit': unit,
    'step': '$step',
    'createdAt': createdAt,
    'changes': [for (final change in changes) change.toJson()],
  };
  factory Counter.fromJson(Map<String, dynamic> value) {
    final counter = Counter(
      id: value['id'] as String,
      name: value['name'] as String,
      unit: value['unit'] as String? ?? '',
      createdAt: value['createdAt'] as String,
      step: _decimal(value['step'] ?? 1),
      changes: [
        for (final row in value['changes'] as List)
          TallyChange.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
      extra: value,
    );
    if (counter.id.isEmpty ||
        counter.name.trim().isEmpty ||
        counter.step.compareTo(Decimal.zero) <= 0 ||
        DateTime.tryParse(counter.createdAt) == null) {
      throw FormatException(tr.tallyInvalidCounter);
    }
    return counter;
  }
}

class TallyDocument {
  const TallyDocument({this.counters = const [], this.extra = const {}});
  final List<Counter> counters;
  final Map<String, dynamic> extra;
  static const schema = 1;

  Counter? find(String id) =>
      counters.where((counter) => counter.id == id).firstOrNull;

  TallyDocument put(Counter counter) => TallyDocument(
    counters: [
      for (final existing in counters)
        if (existing.id == counter.id) counter else existing,
      if (find(counter.id) == null) counter,
    ],
    extra: extra,
  );

  TallyDocument without(String id) => TallyDocument(
    counters: counters.where((counter) => counter.id != id).toList(),
    extra: extra,
  );

  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert({...extra, 'schema': schema, 'app': 'tally', 'revision': newId(), 'counters': counters})}\n';

  factory TallyDocument.decode(String source) {
    try {
      final value =
          jsonDecode(source.startsWith('\uFEFF') ? source.substring(1) : source)
              as Map<String, dynamic>;
      if (value['app'] != 'tally' || value['schema'] != schema) {
        throw NewerFile(tr.tallyUpdateCalicoToOpenThisTally);
      }
      final counters = [
        for (final row in value['counters'] as List)
          Counter.fromJson(Map<String, dynamic>.from(row as Map)),
      ];
      if (counters.map((c) => c.id).toSet().length != counters.length) {
        throw FormatException(tr.daymarkDuplicateIdentifiers);
      }
      return TallyDocument(counters: counters, extra: value);
    } catch (e) {
      if (e is NewerFile) rethrow;
      throw FormatException(tr.tallyCannotReadTheTallyFileIt);
    }
  }
}
