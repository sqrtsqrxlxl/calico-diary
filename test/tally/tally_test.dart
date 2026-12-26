import 'dart:convert';
import 'package:calico/apps/tally/controller.dart';
import 'package:calico/apps/tally/decimal.dart';
import 'package:calico/apps/tally/model.dart';
import 'package:calico/apps/tally/view.dart' show parseAmount;
import 'package:calico/calendar.dart';
import 'package:calico/portable.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fake_clock.dart';
import '../support/memory_directory.dart';

Counter counter({String step = '0.5'}) => Counter(
  id: 'c',
  name: 'Beer',
  unit: 'pint',
  createdAt: '2026-12-01T00:00:00.000Z',
  step: Decimal.parse(step),
);

Future<TallyController> open(MemoryDirectory root, FakeClock clock) async {
  final model = TallyController(
    DataFile(root, 'Tally/tally.json'),
    clock: clock,
  );
  await model.initialize();
  return model;
}

void main() {
  test('decimals are exact and read cleanly', () {
    var sum = Decimal.zero;
    for (var i = 0; i < 10; i++) {
      sum += Decimal.parse('0.1');
    }
    expect('$sum', '1');
    expect((Decimal.parse('0.1') + Decimal.parse('0.2')).label, '0.3');
    expect(Decimal.parse('1.50').label, '1.5');
    expect(Decimal.parse('-.5').signed, '\u22120.5');
    expect('${Decimal.parse('-0.05')}', '-0.05');
    expect(Decimal.parse('+2').signed, '+2');
    expect(Decimal.parse('1234567.25').label, '1,234,567.25');
    expect(Decimal.parse('0.0'), Decimal.zero);
    expect(Decimal.zero.signed, '0');
    for (final bad in ['', '.', '-', '1e3', '1.2.3', 'two', '1.1234567']) {
      expect(() => Decimal.parse(bad), throwsFormatException, reason: bad);
    }
    expect('${parseAmount('0,125')}', '0.125');
    expect('${parseAmount('-1,5')}', '-1.5');
    // It could mean a thousand or one: ask rather than guess.
    expect(() => parseAmount('1,000'), throwsFormatException);
  });

  test('the worked example: half pints yesterday and today', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(DateTime.utc(2026, 12, 25, 20));
    final model = await open(root, clock);
    await model.save(counter());
    Counter now() => model.document.counters.single;
    expect(now().total, Decimal.zero);
    await model.add('c', now().step);
    await model.add('c', now().step);
    clock.instant = DateTime.utc(2026, 12, 26, 9);
    await model.add('c', -now().step);
    expect(now().total.label, '0.5');
    var days = now().sums(TallyPeriod.day, clock);
    expect(days[parseDay('2026-12-25')]!.signed, '+1');
    expect(days[parseDay('2026-12-26')]!.signed, '\u22120.5');
    await model.undo();
    expect(now().total.label, '1');
    expect(now().current(TallyPeriod.day, clock).isZero, true);
    model.dispose();
    final again = await open(root, clock);
    expect(again.document.counters.single.total.label, '1');
    expect(again.document.counters.single.changes.length, 2);
    again.dispose();
  });

  test('every quick tap counts, and they are saved together', () async {
    final root = MemoryDirectory();
    final model = await open(root, FakeClock(DateTime.utc(2026, 12, 26)));
    await model.save(counter(step: '0.1'));
    await Future.wait([
      for (var i = 0; i < 10; i++) model.add('c', Decimal.parse('0.1')),
    ]);
    expect(model.document.counters.single.total.label, '1');
    expect(model.document.counters.single.changes.length, 10);
    await model.undo();
    expect(model.document.counters.single.total.label, '0.9');
    model.dispose();
  });

  test('a new step leaves past changes alone; corrections add up', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(DateTime.utc(2026, 12, 26, 9));
    final model = await open(root, clock);
    await model.save(counter());
    await model.add('c', Decimal.parse('0.5'));
    await model.save(counter(step: '2'));
    Counter now() => model.document.counters.single;
    expect(now().total.label, '0.5');
    expect(now().step.label, '2');
    await model.correct(
      'c',
      now().changes.single,
      amount: Decimal.parse('-3.25'),
      wall: DateTime.utc(2026, 12, 20),
    );
    expect(now().total.label, '\u22123.25');
    expect(now().current(TallyPeriod.day, clock).isZero, true);
    await model.undo();
    expect(now().total.label, '0.5');
    await model.removeChange('c', now().changes.single);
    expect(now().total, Decimal.zero);
    await model.undo();
    expect(now().total.label, '0.5');
    await model.remove('c');
    await model.undo();
    expect(now().changes.length, 1);
    model.dispose();
  });

  test('periods use local days and the chosen first day of the week', () {
    final changes = [
      for (final (i, at) in [
        // 00:30 on Monday 29 March in London, still Sunday in UTC.
        '2027-03-28T23:30:00.000Z',
        // 23:30 on Saturday 27 March.
        '2027-03-27T23:30:00.000Z',
        // 00:30 on 1 April, still March in UTC.
        '2027-03-31T23:30:00.000Z',
      ].indexed)
        TallyChange(
          id: '$i',
          at: DateTime.parse(at),
          amount: Decimal.parse('1'),
        ),
    ];
    final c = counter().copyWith(changes: changes);
    final clock = FakeClock(DateTime.utc(2027, 4, 1, 12), offset: london);
    Map<String, String> sums(TallyPeriod p, {int weekStart = 1}) => {
      for (final e in c.sums(p, clock, weekStart: weekStart).entries)
        '${e.key.month}-${e.key.day}': e.value.label,
    };
    expect(sums(TallyPeriod.day), {'3-29': '1', '3-27': '1', '4-1': '1'});
    expect(sums(TallyPeriod.week), {'3-29': '2', '3-22': '1'});
    expect(sums(TallyPeriod.week, weekStart: 7), {'3-28': '2', '3-21': '1'});
    expect(sums(TallyPeriod.month), {'3-1': '2', '4-1': '1'});
    expect(c.total.label, '3');
  });

  test('a count stays on its day after a journey', () async {
    final root = MemoryDirectory();
    // 07:30 on the 11th in Tokyo, still the 10th in London.
    final clock = FakeClock(
      DateTime.utc(2027, 1, 10, 22, 30),
      offset: (_) => const Duration(hours: 9),
    );
    final model = await open(root, clock);
    await model.save(counter());
    await model.add('c', Decimal.parse('1'));
    clock.offset = london;
    clock.pass(const Duration(hours: 14));
    Counter now() => model.document.counters.single;
    Map<String, String> days() => {
      for (final e in now().sums(TallyPeriod.day, clock).entries)
        '${e.key.month}-${e.key.day}': e.value.label,
    };
    expect(days(), {'1-11': '1'});
    var change = now().changes.single;
    expect(change.offset, 540);
    expect(change.wall(clock), DateTime.utc(2027, 1, 11, 7, 30));

    // A new amount leaves the time alone.
    await model.correct('c', change, amount: Decimal.parse('2'));
    change = now().changes.single;
    expect(change.at, DateTime.utc(2027, 1, 10, 22, 30));
    // A new time is still Tokyo's.
    await model.correct(
      'c',
      change,
      amount: Decimal.parse('2'),
      wall: DateTime(2027, 1, 9, 8),
    );
    change = now().changes.single;
    expect(change.at, DateTime.utc(2027, 1, 8, 23));
    expect(change.offset, 540);
    expect(days(), {'1-9': '2'});
    model.dispose();
  });

  test('a corrected date follows summer time where it was made', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(DateTime.utc(2027, 4, 2, 12), offset: london);
    final model = await open(root, clock);
    await model.save(counter());
    await model.add('c', Decimal.parse('1'));
    Counter now() => model.document.counters.single;
    expect(now().changes.single.offset, 60);
    await model.correct(
      'c',
      now().changes.single,
      amount: Decimal.parse('1'),
      wall: DateTime(2027, 3, 1, 9, 15),
    );
    expect(now().changes.single.at, DateTime.utc(2027, 3, 1, 9, 15));
    expect(now().changes.single.offset, 0);
    model.dispose();
  });

  test('older changes without an offset, or a bad one, still open', () {
    final value = jsonDecode(TallyDocument(counters: [counter()]).encode());
    value['counters'][0]['changes'] = [
      for (final (i, offset) in [null, 'x', 99999].indexed)
        {
          'id': '$i',
          'at': '2027-07-01T23:30:00.000Z',
          'amount': '1',
          'offset': ?offset,
        },
    ];
    final c = TallyDocument.decode(jsonEncode(value)).counters.single;
    final clock = FakeClock(DateTime.utc(2027, 7, 2, 12), offset: london);
    expect(c.sums(TallyPeriod.day, clock), {
      DateTime.utc(2027, 7, 2): Decimal.parse('3'),
    });
  });

  test('amounts are stored as text and unknown fields are kept', () async {
    final root = MemoryDirectory();
    final value = jsonDecode(TallyDocument(counters: [counter()]).encode());
    value['counters'][0]['goal'] = 'none';
    value['counters'][0]['changes'] = [
      {'id': 'x', 'at': '2026-12-26T09:00:00.000Z', 'amount': 0.5, 'note': 'n'},
    ];
    root.files['Tally/tally.json'] = jsonEncode(value);
    final model = await open(root, FakeClock(DateTime.utc(2026, 12, 26, 10)));
    await model.add('c', Decimal.parse('0.25'));
    final saved = jsonDecode(root.files['Tally/tally.json']!)['counters'][0];
    expect(saved['goal'], 'none');
    expect(saved['changes'][0], {
      'id': 'x',
      'at': '2026-12-26T09:00:00.000Z',
      'amount': '0.5',
      'note': 'n',
    });
    expect(saved['changes'][1]['amount'], '0.25');
    expect(saved.containsKey('total'), false);
    model.dispose();
  });
}
