import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../model.dart' show newId;
import 'controller.dart';
import 'model.dart';

class MediaLogHome extends StatefulWidget {
  const MediaLogHome({
    super.key,
    required this.controller,
    required this.onApps,
    required this.onDataFolder,
  });
  final MediaController controller;
  final VoidCallback onApps, onDataFolder;
  @override
  State<MediaLogHome> createState() => _MediaLogHomeState();
}

class _MediaLogHomeState extends State<MediaLogHome>
    with WidgetsBindingObserver {
  MediaController get model => widget.controller;
  String search = '', grouping = 'status';
  String? tagFilter;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    model.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _refresh() {
    if (!model.busy) unawaited(model.refresh().catchError((Object _) {}));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    timer?.cancel();
    model.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _edit([MediaEntry? entry]) => showDialog<void>(
    context: context,
    builder: (_) => EntryEditor(controller: model, entry: entry),
  );
  Future<void> _tags() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => TagManager(controller: model),
  );
  Future<void> _action(MediaEntry entry, String action) async {
    if (action == 'edit') {
      await _edit(entry);
      return;
    }
    if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete entry?'),
          content: Text(entry.title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    try {
      if (action == 'delete') {
        await model.removeEntry(entry.id);
      } else {
        await model.saveEntry(
          MediaEntry.fromJson({
            ...entry.toJson(),
            'status': action,
            'updatedAt': DateTime.now().toUtc().toIso8601String(),
          }),
        );
      }
    } catch (_) {
      /* The persistent error is displayed with reload controls. */
    }
  }

  @override
  Widget build(BuildContext context) {
    final tags = {for (final tag in model.document.tags) tag.id: tag};
    final query = search.trim().toLowerCase();
    final entries =
        model.document.entries
            .where(
              (entry) =>
                  (tagFilter == null || entry.tagId == tagFilter) &&
                  (query.isEmpty ||
                      '${entry.title}\n${entry.description}\n${tags[entry.tagId]?.name}'
                          .toLowerCase()
                          .contains(query)),
            )
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final groups = grouping == 'status'
        ? [
            for (final status in MediaStatus.values)
              (
                status.label,
                entries.where((entry) => entry.status == status).toList(),
              ),
          ]
        : [
            for (final tag
                in (model.document.tags.toList()..sort(
                  (a, b) =>
                      a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                )))
              if (!tag.archived ||
                  entries.any((entry) => entry.tagId == tag.id))
                (
                  tag.name,
                  entries.where((entry) => entry.tagId == tag.id).toList(),
                ),
          ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Applications',
                        onPressed: widget.onApps,
                        icon: const Icon(Icons.apps_rounded),
                      ),
                      const Expanded(
                        child: Text(
                          'MochaList',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tags',
                        onPressed: _tags,
                        icon: const Icon(Icons.sell_outlined, size: 21),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'More',
                        onSelected: (value) {
                          if (value == 'folder') widget.onDataFolder();
                          if (value == 'reload') _refresh();
                          if (value == 'undo') {
                            unawaited(model.undo().catchError((Object _) {}));
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'folder',
                            child: Text('Data folder'),
                          ),
                          const PopupMenuItem(
                            value: 'reload',
                            child: Text('Reload'),
                          ),
                          PopupMenuItem(
                            value: 'undo',
                            enabled: model.canUndo,
                            child: const Text('Undo'),
                          ),
                        ],
                      ),
                      IconButton.filled(
                        tooltip: 'Add entry',
                        onPressed: () => _edit(),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Find an entry…',
                            prefixIcon: Icon(Icons.search, size: 19),
                            isDense: true,
                          ),
                          onChanged: (value) => setState(() {
                            search = value;
                          }),
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Filter by tag',
                        icon: Icon(
                          Icons.filter_list,
                          color: tagFilter == null ? ink : accent,
                        ),
                        onSelected: (value) => setState(() {
                          tagFilter = value.isEmpty ? null : value;
                        }),
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: '',
                            child: Text('All tags'),
                          ),
                          for (final tag in model.document.tags)
                            PopupMenuItem(value: tag.id, child: Text(tag.name)),
                        ],
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Group entries',
                        icon: const Icon(Icons.view_agenda_outlined, size: 21),
                        initialValue: grouping,
                        onSelected: (value) => setState(() {
                          grouping = value;
                        }),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'status',
                            child: Text('Group by status'),
                          ),
                          PopupMenuItem(
                            value: 'tag',
                            child: Text('Group by tag'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (tagFilter != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InputChip(
                        label: Text(tags[tagFilter]?.name ?? ''),
                        onDeleted: () => setState(() {
                          tagFilter = null;
                        }),
                      ),
                    ),
                  if (model.error != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            model.error!,
                            style: const TextStyle(color: accent, fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Reload'),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final group in groups) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    group.$1,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${group.$2.length}',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final entry in group.$2)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(color: line),
                                ),
                                child: ListTile(
                                  onTap: () => _edit(entry),
                                  title: Text(
                                    entry.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${grouping == 'status' ? tags[entry.tagId]!.name : entry.status.label}${entry.rating == null ? '' : ' · ${ratingLabel(entry.rating!)} / 5'}',
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      if (entry.description.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 5,
                                          ),
                                          child: Text(
                                            entry.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: muted,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    tooltip: 'Entry actions',
                                    onSelected: (value) =>
                                        _action(entry, value),
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                      for (final status in MediaStatus.values)
                                        PopupMenuItem(
                                          value: status.id,
                                          child: Text(status.label),
                                        ),
                                      const PopupMenuDivider(),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String ratingLabel(double rating) => rating == rating.roundToDouble()
    ? '${rating.toInt()}'
    : rating.toStringAsFixed(1);

class EntryEditor extends StatefulWidget {
  const EntryEditor({super.key, required this.controller, this.entry});
  final MediaController controller;
  final MediaEntry? entry;
  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  late final title = TextEditingController(text: widget.entry?.title ?? '');
  late final description = TextEditingController(
    text: widget.entry?.description ?? '',
  );
  late String? tagId =
      widget.entry?.tagId ??
      widget.controller.document.tags
          .where((tag) => !tag.archived)
          .firstOrNull
          ?.id;
  late MediaStatus status = widget.entry?.status ?? MediaStatus.planned;
  late int? rating = widget.entry?.rating == null
      ? null
      : (widget.entry!.rating! * 2).round();
  bool saving = false;
  String? error;
  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (title.text.trim().isEmpty || tagId == null) {
      setState(() {
        error = 'Enter a title and choose a tag.';
      });
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      await widget.controller.saveEntry(
        MediaEntry(
          id: widget.entry?.id ?? newId(),
          title: title.text.trim(),
          description: description.text.trim(),
          tagId: tagId!,
          status: status,
          rating: rating == null ? null : rating! / 2,
          createdAt: widget.entry?.createdAt ?? now,
          updatedAt: now,
          extra: widget.entry?.extra ?? {},
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.entry == null ? 'Add entry' : 'Edit entry'),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('media-title'),
              controller: title,
              autofocus: widget.entry == null,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Title',
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const ValueKey('media-tag'),
              initialValue: tagId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Tag'),
              items: [
                for (final tag in widget.controller.document.tags)
                  if (!tag.archived || tag.id == tagId)
                    DropdownMenuItem(value: tag.id, child: Text(tag.name)),
              ],
              onChanged: saving
                  ? null
                  : (value) => setState(() {
                      tagId = value;
                    }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<MediaStatus>(
              key: const ValueKey('media-status'),
              initialValue: status,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                for (final value in MediaStatus.values)
                  DropdownMenuItem(value: value, child: Text(value.label)),
              ],
              onChanged: saving
                  ? null
                  : (value) => setState(() {
                      status = value!;
                    }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              key: const ValueKey('media-rating'),
              initialValue: rating,
              hint: const Text('Unrated'),
              decoration: const InputDecoration(labelText: 'Rating'),
              items: [
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('Unrated'),
                ),
                for (var step = 0; step <= 10; step++)
                  DropdownMenuItem(
                    value: step,
                    child: Text('${ratingLabel(step / 2)} / 5'),
                  ),
              ],
              onChanged: saving
                  ? null
                  : (value) => setState(() {
                      rating = value;
                    }),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('media-description'),
              controller: description,
              minLines: 2,
              maxLines: 5,
              maxLength: 10000,
              decoration: const InputDecoration(
                labelText: 'Description',
                counterText: '',
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error!,
                  style: const TextStyle(color: accent, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: saving ? null : _save, child: const Text('Save')),
    ],
  );
}

class TagManager extends StatelessWidget {
  const TagManager({super.key, required this.controller});
  final MediaController controller;
  Future<void> _edit(BuildContext context, [MediaTag? tag]) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _TagEditor(controller: controller, tag: tag),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tags',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Add tag',
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final tag in controller.document.tags)
                      ListTile(
                        title: Text(
                          tag.name,
                          style: TextStyle(color: tag.archived ? muted : ink),
                        ),
                        onTap: () => _edit(context, tag),
                        trailing: IconButton(
                          tooltip: tag.archived ? 'Restore tag' : 'Archive tag',
                          icon: Icon(
                            tag.archived
                                ? Icons.unarchive_outlined
                                : Icons.archive_outlined,
                            size: 20,
                          ),
                          onPressed: () async {
                            try {
                              await controller.saveTag(
                                MediaTag(
                                  id: tag.id,
                                  name: tag.name,
                                  archived: !tag.archived,
                                  extra: tag.extra,
                                ),
                              );
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text('$e')));
                              }
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TagEditor extends StatefulWidget {
  const _TagEditor({required this.controller, this.tag});
  final MediaController controller;
  final MediaTag? tag;
  @override
  State<_TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<_TagEditor> {
  late final name = TextEditingController(text: widget.tag?.name ?? '');
  String? error;
  bool saving = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.tag == null ? 'Add tag' : 'Edit tag'),
    content: TextField(
      key: const ValueKey('media-tag-name'),
      controller: name,
      autofocus: true,
      maxLength: 80,
      decoration: InputDecoration(
        labelText: 'Name',
        errorText: error,
        counterText: '',
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: saving
            ? null
            : () async {
                if (name.text.trim().isEmpty) {
                  setState(() {
                    error = 'Enter a name';
                  });
                  return;
                }
                if (widget.controller.document.tags.any(
                  (tag) =>
                      tag.id != widget.tag?.id &&
                      tag.name.toLowerCase() == name.text.trim().toLowerCase(),
                )) {
                  setState(() {
                    error = 'A tag with this name already exists';
                  });
                  return;
                }
                setState(() {
                  saving = true;
                  error = null;
                });
                try {
                  await widget.controller.saveTag(
                    MediaTag(
                      id: widget.tag?.id ?? newId(),
                      name: name.text.trim(),
                      archived: widget.tag?.archived ?? false,
                      extra: widget.tag?.extra ?? {},
                    ),
                  );
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  if (mounted) {
                    setState(() {
                      error = '$e';
                      saving = false;
                    });
                  }
                }
              },
        child: const Text('Save'),
      ),
    ],
  );
}
