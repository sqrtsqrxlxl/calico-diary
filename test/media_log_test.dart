import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/media_log/model.dart';
import 'package:kronoblok/apps/media_log/controller.dart';
import 'package:kronoblok/apps/media_log/view.dart';
import 'package:kronoblok/portable.dart';
import 'package:kronoblok/workspace.dart';
import 'package:kronoblok/suite.dart';
import 'support/memory_directory.dart';

MediaEntry example({String id = 'stable-entry', double? rating}) => MediaEntry(
  id: id,
  title: 'The Trial',
  description: 'A note',
  tagId: 'book',
  status: MediaStatus.finished,
  rating: rating,
  createdAt: '2026-11-05T12:00:00Z',
  updatedAt: '2026-11-05T12:00:00Z',
);

void main() {
  testWidgets('MochaList opens from the shared launcher and returns to it', (
    tester,
  ) async {
    final root = MemoryDirectory();
    root.files['Collection/media-log.json'] = MediaDocument.empty()
        .copyWith(entries: [example(rating: 4.5)])
        .encode();
    final workspace = AppWorkspace();
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MochaList'));
    await tester.pumpAndSettle();
    expect(find.text('The Trial'), findsOneWidget);
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(root.files.length, 1);
    await tester.pumpWidget(const SizedBox());
    workspace.dispose();
  });
  test(
    'single-file persistence distinguishes unrated and zero; tag rename and undo preserve entry IDs',
    () async {
      final root = MemoryDirectory();
      final file = DataFile(root, 'MochaList/media-log.json');
      final model = MediaController(file);
      await model.initialize();
      await model.saveEntry(example(rating: 0));
      await model.saveTag(const MediaTag(id: 'book', name: 'Books'));
      await model.saveTag(
        const MediaTag(id: 'book', name: 'Books', archived: true),
      );
      final reopened = MediaController(file);
      await reopened.initialize();
      expect(reopened.document.entries.single.id, 'stable-entry');
      expect(reopened.document.entries.single.rating, 0);
      expect(
        reopened.document.tags.firstWhere((tag) => tag.id == 'book').archived,
        true,
      );
      await reopened.removeEntry('stable-entry');
      await reopened.undo();
      expect(reopened.document.entries.single.id, 'stable-entry');
      expect(root.files.keys, ['MochaList/media-log.json']);
      model.dispose();
      reopened.dispose();
    },
  );

  test(
    'all half-point ratings round trip; invalid ratings cannot overwrite data',
    () async {
      final root = MemoryDirectory();
      final file = DataFile(root, 'media-log.json');
      final model = MediaController(file);
      await model.initialize();
      for (var step = 0; step <= 10; step++) {
        await model.saveEntry(example(rating: step / 2));
        expect(
          MediaDocument.decode(root.files[file.path]!).entries.single.rating,
          step / 2,
        );
      }
      final saved = root.files[file.path];
      for (final invalid in [-0.5, 3.2, 5.5, double.nan]) {
        await expectLater(
          model.saveEntry(example(rating: invalid)),
          throwsA(anything),
        );
        expect(root.files[file.path], saved);
      }
      await model.saveEntry(example());
      expect(model.document.entries.single.rating, isNull);
      model.dispose();
    },
  );

  test(
    'versioned data retains unknown extension fields for future updates and imports',
    () {
      final value =
          jsonDecode(
                MediaDocument.empty()
                    .copyWith(entries: [example(rating: 4.5)])
                    .encode(),
              )
              as Map<String, dynamic>;
      value['futureSettings'] = {'example': true};
      (value['tags'] as List).first['customField'] = 'preserve';
      (value['entries'] as List).first['externalRefs'] = {
        'future-service': '123',
      };
      final next =
          jsonDecode(MediaDocument.decode(jsonEncode(value)).encode()) as Map;
      expect(next['futureSettings'], {'example': true});
      expect(next['tags'].first['customField'], 'preserve');
      expect(next['entries'].first['externalRefs'], {'future-service': '123'});
      expect(next['entries'].first['id'], 'stable-entry');
      expect(next['schema'], 1);
    },
  );

  test(
    'stale writes, missing files and future schemas preserve the authoritative file',
    () async {
      final root = MemoryDirectory();
      final file = DataFile(root, 'media-log.json');
      final a = MediaController(file), b = MediaController(file);
      await a.initialize();
      await b.initialize();
      await a.saveEntry(example());
      await expectLater(
        b.saveEntry(example(id: 'other')),
        throwsA(isA<DataChanged>()),
      );
      expect(b.document.entries, isEmpty);
      await b.refresh();
      expect(b.document.entries.single.id, 'stable-entry');
      final future = jsonDecode(root.files[file.path]!) as Map;
      future['schema'] = 2;
      root.files[file.path] = jsonEncode(future);
      await expectLater(a.refresh(), throwsFormatException);
      await expectLater(
        a.saveEntry(example(rating: 5)),
        throwsA(isA<DataChanged>()),
      );
      expect(jsonDecode(root.files[file.path]!)['schema'], 2);
      root.files.clear();
      await expectLater(b.refresh(), throwsA(anything));
      expect(root.files, isEmpty);
      a.dispose();
      b.dispose();
    },
  );

  test(
    'workspace discovers a custom-named media database in existing subfolders',
    () async {
      final root = MemoryDirectory();
      root.files['My collection/Archive/library.json'] = MediaDocument.empty()
          .copyWith(entries: [example()])
          .encode();
      final workspace = AppWorkspace();
      await workspace.use(root);
      expect(workspace.candidates[PersonalApp.media], [
        'My collection/Archive/library.json',
      ]);
      final model = await workspace.openMedia(
        workspace.candidates[PersonalApp.media]!.single,
      );
      expect(model.document.entries.single.id, 'stable-entry');
      expect(root.files.length, 1);
      model.dispose();
      workspace.dispose();
    },
  );

  testWidgets(
    'phone: add an entry with half-point rating, group by tag, edit tag name, and reopen',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final root = MemoryDirectory();
      final model = MediaController(DataFile(root, 'media-log.json'));
      await model.initialize();
      await tester.pumpWidget(
        MaterialApp(
          home: MediaLogHome(
            controller: model,
            onApps: () {},
            onDataFolder: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add entry'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('media-title')),
        'The Trial',
      );
      await tester.enterText(
        find.byKey(const ValueKey('media-description')),
        'Read this autumn',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('media-status')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('media-status')),
          matching: find.text('Finished'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('media-rating')));
      await tester.pumpAndSettle();
      // The left half of the fifth star is four and a half.
      await tester.tapAt(
        tester.getTopLeft(find.byKey(const ValueKey('media-rating'))) +
            const Offset(34 * 4 + 10, 17),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rating · 4.5 / 5'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(model.document.entries.single.rating, 4.5);
      expect(model.document.entries.single.status, MediaStatus.finished);
      final id = model.document.entries.single.id;
      await tester.tap(find.byTooltip('Group entries'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<String>, 'Group by tag'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Book'), findsWidgets);
      await tester.tap(find.byTooltip('Tags'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('media-tag-name')),
        'Books',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        model.document.tags.firstWhere((tag) => tag.id == 'book').name,
        'Books',
      );
      final reopened = MediaController(model.file);
      await reopened.initialize();
      expect(reopened.document.entries.single.id, id);
      expect(reopened.document.entries.single.description, 'Read this autumn');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
      reopened.dispose();
    },
  );
}
