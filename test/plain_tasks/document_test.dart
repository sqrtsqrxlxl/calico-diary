import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/document.dart';

void main() {
  closingMarkerTests();
  test('descriptions are the > lines under a task, and edit in place', () {
    const source =
        'List\r\n===A===\r\n  [] Tea; **\r\n    > Green\r\n    >\r\n    > Loose leaf\r\n'
        '[] Milk\r\n> milk note\r\n';
    final doc = TodoDocument.parse(source);
    expect(doc.tasks.first.description, 'Green\n\nLoose leaf');
    expect(doc.tasks.first.noteEnd, 6);
    expect(doc.tasks.last.description, 'milk note');
    expect(doc.warnings, isEmpty);

    final edited = doc.updateTask(
      doc.tasks.first,
      title: 'Tea',
      due: '',
      notify: '',
      stars: 2,
      description: 'Sencha',
    );
    expect(
      edited,
      'List\r\n===A===\r\n  [] Tea; **\r\n    > Sencha\r\n'
      '[] Milk\r\n> milk note\r\n',
    );
    final cleared = TodoDocument.parse(edited);
    expect(
      cleared.updateTask(
        cleared.tasks.first,
        title: 'Tea',
        due: '',
        notify: '',
        stars: 2,
        description: '',
      ),
      'List\r\n===A===\r\n  [] Tea; **\r\n[] Milk\r\n> milk note\r\n',
    );
    // Editing without a description leaves the > lines alone.
    expect(
      doc.updateTask(
        doc.tasks.first,
        title: 'Tea',
        due: '',
        notify: '',
        stars: 2,
      ),
      source,
    );
    // Toggling keeps the description.
    expect(
      TodoDocument.parse(doc.toggle(doc.tasks.first)).tasks.first.description,
      'Green\n\nLoose leaf',
    );
  });

  test('a description on the last line, and a new task with one', () {
    final doc = TodoDocument.parse('L\n[] Tea');
    final edited = doc.updateTask(
      doc.tasks.single,
      title: 'Tea',
      due: '',
      notify: '',
      stars: 0,
      description: 'Hot\nNo sugar',
    );
    expect(edited, 'L\n[] Tea\n  > Hot\n  > No sugar');
    final added = TodoDocument.parse(
      'L\n',
    ).add('Milk', null, description: 'Oat');
    expect(added, 'L\n[] Milk\n  > Oat\n');
    expect(TodoDocument.parse(added).tasks.single.description, 'Oat');
  });

  test('deleting a task removes its description too', () {
    final doc = TodoDocument.parse('L\n[] Tea\n  > Hot\n[] Milk\n');
    expect(doc.deleteTask(doc.tasks.first), 'L\n[] Milk\n');
    expect(doc.deleteTask(doc.tasks.last), 'L\n[] Tea\n  > Hot\n');
  });
  test(
    'scratch pad: hierarchy, stars, metadata and cross-list dependencies',
    () {
      final source = File(
        'assets/plain_tasks/scratchpad.txt',
      ).readAsStringSync();
      final doc = TodoDocument.parse(source);
      expect(doc.tasks.length, 8);
      expect(doc.warnings, isEmpty);
      expect(doc.tasks.first.dueDate, DateTime.utc(2026, 11, 3, 12, 23, 34));
      expect(doc.tasks.first.notify, '2026-11-03 08:12:12');
      expect(doc.tasks[2].parent, doc.tasks[1]);
      expect(doc.tasks[2].waiting, false);
      expect(doc.tasks[3].waiting, true);
      expect(doc.tasks[4].stars, 5);
      expect(doc.tasks[5].stars, 2);
      expect(doc.tasks.last.parent, doc.tasks[2]);
      expect(doc.tasks.last.waiting, true);
      final next = TodoDocument.parse(doc.toggle(doc.tasks[2]));
      expect(next.tasks[3].waiting, false);
      expect(next.tasks.last.waiting, false);
      final undone = TodoDocument.parse(next.toggle(next.tasks[2]));
      expect(undone.tasks.last.waiting, true);
    },
  );

  test(
    'toggle preserves comments, Unicode, BOM, mixed endings and unknown fields',
    () {
      const source =
          '\uFEFF  [] 中文 🪴; custom thing;; *****;\r\n# untouched\n\r\n';
      final doc = TodoDocument.parse(source);
      expect(doc.toggle(doc.tasks.single), source.replaceFirst('[]', '[x]'));
      expect(
        TodoDocument.parse(doc.toggle(doc.tasks.single)).tasks.single.done,
        true,
      );
    },
  );

  test(
    'parent resets at headings; broken, ambiguous and cyclic links stay waiting',
    () {
      final doc = TodoDocument.parse(
        'L\n===One===\n[x] Done\n===Two===\n-> [] No parent\n'
        '{L/9 | "Missing"} -> [] Missing\n'
        '{L/2 | "B"} -> [] A\n{L/2 | "A"} -> [] B\n'
        '[] Duplicate\n[] Duplicate\n{L/2 | "Duplicate"} -> [] Ambiguous\n',
      );
      expect(doc.tasks[1].waiting, true);
      expect(doc.tasks[2].warning, 'Parent not found');
      expect(doc.tasks[3].warning, 'Circular dependency');
      expect(doc.tasks[4].warning, 'Circular dependency');
      expect(doc.tasks.last.warning, 'Parent reference is ambiguous');
    },
  );

  test('add inserts in chosen section without moving other content', () {
    const source = 'L\r\n===One===\r\n[] A\r\n# keep\r\n===Two===\r\n[] B';
    final doc = TodoDocument.parse(source);
    final group = doc.tasks.first.group;
    expect(
      doc.add('C', group, stars: 2),
      source.replaceFirst('===Two===', '[] C; **\r\n===Two==='),
    );
    final next = TodoDocument.parse(doc.add('D', doc.tasks.last.group));
    expect(next.tasks.last.title, 'D');
    expect(next.tasks.last.group.headings, ['Two']);
  });

  test('date offsets and local dates', () {
    expect(
      parseTaskDate('2026-11-03 12:00:00 GMT+5:30'),
      DateTime.utc(2026, 11, 3, 6, 30),
    );
    expect(
      parseTaskDate('2026-11-03 12:00:00 GMT-4'),
      DateTime.utc(2026, 11, 3, 16),
    );
    expect(parseTaskDate('2026-11-03 12:00:00')!.isUtc, false);
    expect(parseTaskDate('nonsense'), isNull);
  });

  test('editing an upcoming task preserves surrounding file content', () {
    const source = 'List\r\n[] Parent\r\n# keep\r\n-> [] Child; custom field;';
    final document = TodoDocument.parse(source);
    final next = document.editTask(
      document.tasks.last,
      '-> [] Renamed; custom field; **;',
    );
    expect(
      next,
      source.replaceFirst('Child; custom field;', 'Renamed; custom field; **;'),
    );
    expect(TodoDocument.parse(next).tasks.last.parent!.title, 'Parent');
  });

  test('10,000 linked tasks parse without recursion', () {
    final source = StringBuffer('L\n===Tasks===\n[x] Start\n');
    for (var i = 0; i < 10000; i++) {
      source.writeln('-> [] Task $i');
    }
    final watch = Stopwatch()..start();
    final doc = TodoDocument.parse(source.toString());
    watch.stop();
    expect(doc.tasks.length, 10001);
    expect(doc.warnings, isEmpty);
    expect(doc.tasks[1].waiting, false);
    expect(doc.tasks.last.waiting, true);
    // Broad ceiling catches accidental quadratic resolution without a flaky microbenchmark.
    expect(watch.elapsed.inSeconds, lessThan(5));
    // ignore: avoid_print
    print('Parsed 10,001 tasks in ${watch.elapsedMilliseconds} ms.');
  });
}

// Regression: new tasks used to land after the closing marker.
void closingMarkerTests() {
  test('new tasks stay inside the closing marker', () {
    const source = '<Todo-List>\nHome\n===One===\n[] A\n</Todo-List>\n';
    final doc = TodoDocument.parse(source);
    const expected = '<Todo-List>\nHome\n===One===\n[] A\n[] B\n</Todo-List>\n';
    expect(doc.add('B', doc.groups.last), expected);
    expect(doc.add('B', null), expected);
    expect(TodoDocument.parse('[] A').add('B', null), '[] A\n[] B\n');
  });
}
