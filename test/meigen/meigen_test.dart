import 'package:calico/apps/meigen/controller.dart';
import 'package:calico/apps/meigen/model.dart';
import 'package:calico/portable.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fake_clock.dart';
import '../support/memory_directory.dart';

const path = 'Meigen/meigen.md';

Future<MeigenController> open(MemoryDirectory root, FakeClock clock) async {
  final model = MeigenController(DataFile(root, path), clock: clock);
  await model.initialize();
  return model;
}

DateTime at(String time) => DateTime.parse('2026-12-26T${time}Z');

void main() {
  test('one hour from 17:41:30, whatever happens in between', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(at('17:41:30'));
    var model = await open(root, clock);
    expect(model.eligible, true);
    final line = await model.submit('  Tea first, then the world. ☕  ');
    expect(line.text, 'Tea first, then the world. ☕');

    clock.instant = at('17:55:00');
    await model.correct(line.id, 'Tea first; then the world.');
    expect(model.document.visible.single.at, at('17:41:30'));
    model.dispose();

    model = await open(root, clock);
    for (final time in ['18:00:00', '18:41:29', '18:41:29.999']) {
      clock.instant = at(time);
      expect(model.eligible, false, reason: time);
      await expectLater(model.submit('More'), throwsA(isA<LineRefused>()));
    }
    // The other side of the world, where it is already tomorrow.
    clock.offset = (_) => const Duration(hours: 13);
    expect(model.eligible, false);
    clock.instant = at('18:41:30');
    expect(model.eligible, true);
    await model.submit('Another');
    expect(model.document.visible.length, 2);
    expect(model.document.visible.first.text, 'Another');
    expect(model.document.visible.first.day, DateTime.utc(2026, 12, 27));
    expect(model.document.visible.first.time, '07:41');
    expect(model.document.visible.last.time, '17:41');
    model.dispose();
  });

  test('two taps save one line', () async {
    final model = await open(MemoryDirectory(), FakeClock(at('09:00:00')));
    final results = await Future.wait([
      for (var i = 0; i < 2; i++)
        model.submit('Once').then((_) => true, onError: (_) => false),
    ]);
    expect(results, [true, false]);
    expect(model.document.lines.length, 1);
    model.dispose();
  });

  test('blank and several lines are refused; one emoji is enough', () {
    for (final bad in ['', '   ', '\n\n', 'a\nb', 'a\r\nb', 'a\u2028b']) {
      expect(() => cleanLine(bad), throwsA(isA<LineRefused>()), reason: bad);
    }
    expect(cleanLine('Dr. No, e.g. 3.14\n'), 'Dr. No, e.g. 3.14');
    expect(cleanLine('🌧'), '🌧');
  });

  test('deleting a line does not free the next one early', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(at('09:00:00'));
    var model = await open(root, clock);
    final line = await model.submit('Regrettable words');
    await model.remove(line.id);
    expect(model.document.visible, isEmpty);
    expect(root.files[path], isNot(contains('Regrettable')));
    model.dispose();
    model = await open(root, clock);
    expect(model.eligible, false);
    clock.pass(cooldown);
    expect(model.eligible, true);
    model.dispose();
  });

  test('a failed write keeps the wait from starting', () async {
    final root = MemoryDirectory();
    final model = await open(root, FakeClock(at('09:00:00')));
    root.writeBlocked = true;
    await expectLater(model.submit('Hello'), throwsStateError);
    expect(model.eligible, true);
    expect(model.document.lines, isEmpty);
    root.writeBlocked = false;
    await model.submit('Hello');
    expect(model.eligible, false);
    model.dispose();
  });

  test('a line that synced in just before counts', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(at('09:00:00'));
    final phone = await open(root, clock), pc = await open(root, clock);
    await pc.submit('From the PC');
    clock.pass(const Duration(minutes: 1));
    expect(phone.eligible, true, reason: 'not read yet');
    await expectLater(phone.submit('Phone'), throwsA(isA<LineRefused>()));
    expect(phone.document.visible.single.text, 'From the PC');
    phone.dispose();
    pc.dispose();
  });

  test('lines from two disconnected devices are both kept', () async {
    final phoneRoot = MemoryDirectory(), pcRoot = MemoryDirectory();
    final clock = FakeClock(at('09:00:00'));
    final setup = await open(phoneRoot, clock);
    final shared = await setup.submit('Shared');
    setup.dispose();
    pcRoot.files.addAll(phoneRoot.files);
    clock.instant = at('12:00:00');
    final phone = await open(phoneRoot, clock);
    await phone.submit('Phone');
    await phone.remove(shared.id);
    clock.instant = at('12:20:00');
    final pc = await open(pcRoot, clock);
    await pc.submit('PC');

    // Syncthing gives each device both versions, one under a conflict name.
    const conflict = 'Meigen/meigen.sync-conflict-20261226-122500-ABCDEFG.md';
    phoneRoot.files[conflict] = pcRoot.files[path]!;
    pcRoot.files[conflict] = phoneRoot.files[path]!;
    await phone.refresh();
    await pc.refresh();
    for (final model in [phone, pc]) {
      expect(model.document.visible.map((l) => l.text), ['PC', 'Phone']);
      expect(model.document.unlocksAt, at('13:20:00'));
      expect(model.error, null);
    }
    // The same bytes on both, so merging does not cause the next conflict.
    expect(phoneRoot.files, pcRoot.files);
    expect(phoneRoot.files.keys, [path]);
    phone.dispose();
    pc.dispose();
  });

  test('notes added by hand stay in the file', () async {
    final root = MemoryDirectory();
    root.files[path] = '\uFEFF# My quotes\r\n\r\n- not a saved line\r\n';
    final model = await open(root, FakeClock(at('09:00:00')));
    expect(model.document.lines, isEmpty);
    await model.submit('Ends like <!-- this -->');
    expect(
      root.files[path],
      startsWith(
        '# My quotes\n\n- not a saved line\n'
        '- 2026-12-26T09:00:00.000+00:00 · Ends like <!-- this --> <!-- ',
      ),
    );
    await model.refresh();
    expect(model.document.visible.single.text, 'Ends like <!-- this -->');
    model.dispose();
  });

  test('a look is optional, kept in the line and survives a merge', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(at('09:00:00'));
    final model = await open(root, clock);
    final line = await model.submit(
      'Tea first',
      const LineStyle(emoji: '👩‍🔬', color: 0xffd4a5a5, pattern: 'dots'),
    );
    expect(
      root.files[path],
      contains(
        'Tea first <!-- ${line.id} emoji=👩‍🔬 color=#d4a5a5 pattern=dots -->',
      ),
    );
    clock.pass(const Duration(minutes: 1));
    await model.correct(
      line.id,
      'Tea first',
      const LineStyle(pattern: 'waves'),
    );
    await model.correct(line.id, 'Tea second');
    await model.refresh();
    final read = MeigenDocument.decode(root.files[path]!).visible.single;
    expect(read.text, 'Tea second');
    expect(read.style.pattern, 'waves');
    expect(read.style.color, null);
    expect(read.edited, at('09:01:00'));
    await model.remove(line.id);
    expect(root.files[path], isNot(contains('waves')));
    model.dispose();
  });
}
