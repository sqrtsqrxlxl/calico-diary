import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/document.dart';
import 'package:kronoblok/apps/plain_tasks/outline.dart';

void main() {
  test('scratchpad renders title, H1, H2 and H3 separately in file order', () {
    final document = TodoDocument.parse(
      File('assets/plain_tasks/scratchpad.txt').readAsStringSync(),
    );
    final outline = buildOutline(document, view: TaskView.all);
    expect(outline.whereType<OutlineHeading>().map((h) => (h.title, h.level)), [
      ('My Day', 0),
      ('Section one', 1),
      ('Subheading one', 2),
      ('Subheading two', 3),
      ('Section Two', 1),
      ('Title two', 0),
      ('Section one', 1),
    ]);
    final tasks = outline.whereType<OutlineTask>().toList();
    expect(tasks.map((r) => r.task.title), [
      'Buy foo',
      'Foobar',
      'Combine foo and foobar',
      'Fools the bars',
      'Honoshi',
      'Love',
      'Buy water',
      'Bartender',
    ]);
    expect(tasks[1].contextOnly, false);
    expect(tasks[2].depth, 1);
    expect(tasks[3].depth, 2);
    expect(tasks.last.task.group.list, 'Title two');
    expect(tasks.last.task.waiting, true);
    // To do leaves finished tasks out, even as context for their children.
    final todo = buildOutline(document).whereType<OutlineTask>().toList();
    expect(todo.where((r) => r.task.done), isEmpty);
    expect(todo.map((r) => r.task.title), isNot(contains('Foobar')));
  });

  test(
    'search keeps ancestors and completion retains dependent task placement',
    () {
      final doc = TodoDocument.parse(
        'List\n===Section===\n[] Parent\n-> [] Child\n-> [] Grandchild\n',
      );
      final search = buildOutline(
        doc,
        search: 'Grandchild',
      ).whereType<OutlineTask>().toList();
      expect(search.map((r) => r.task.title), [
        'Parent',
        'Child',
        'Grandchild',
      ]);
      expect(search.map((r) => r.contextOnly), [true, true, false]);
      final next = TodoDocument.parse(doc.toggle(doc.tasks.first));
      final rows = buildOutline(
        next,
        view: TaskView.all,
      ).whereType<OutlineTask>().toList();
      expect(rows[0].contextOnly, false);
      expect(rows[0].task.done, true);
      expect(rows[1].task.waiting, false);
      expect(rows[2].task.waiting, true);
      expect(rows.map((r) => r.depth), [0, 1, 2]);
      final todo = buildOutline(next).whereType<OutlineTask>().toList();
      expect(todo.map((r) => r.task.title), ['Child', 'Grandchild']);
      expect(todo.map((r) => r.depth), [0, 1]);
    },
  );

  test(
    'empty categories remain visible; cyclic dependencies remain editable',
    () {
      final doc = TodoDocument.parse(
        'List\n===Empty===\n===Tasks===\n{List/2 | "B"} -> [] A\n{List/2 | "A"} -> [] B\n',
      );
      final outline = buildOutline(doc);
      expect(outline.whereType<OutlineHeading>().map((h) => h.title), [
        'List',
        'Empty',
        'Tasks',
      ]);
      expect(outline.whereType<OutlineTask>().length, 2);
      expect(buildOutline(doc, search: 'no match'), isEmpty);
    },
  );

  test('My Day shows first wherever it sits in the file', () {
    final doc = TodoDocument.parse(
      'My list\n===Later===\n[] Paint\n\n---\n\nMy Day\n[] Tea\n',
    );
    expect(doc.listNames, ['My Day', 'My list']);
    final headings = buildOutline(doc)
        .whereType<OutlineHeading>()
        .where((h) => h.level == 0)
        .map((h) => h.title);
    expect(headings, ['My Day', 'My list']);
    expect(
      buildOutline(doc).whereType<OutlineTask>().map((r) => r.task.title),
      ['Tea', 'Paint'],
    );
  });
}
