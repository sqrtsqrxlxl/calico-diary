import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../tool_page.dart' show StoredLength;
import '../../model.dart' show newId;
import '../../portable.dart' show describeError;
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
          title: Text(tr.mediaDeleteEntry),
          content: Text(tr.mediaWillBeRemovedFromYourList(title: entry.title)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: danger),
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr.commonDelete),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    if (action == entry.status.id) return;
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
      return;
    }
    if (!mounted) return;
    // Every change here is one tap, so each gets a way back.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: noticeTime,
          content: Text(
            action == 'delete'
                ? tr.daymarkDeleted(title: entry.title)
                : tr.mediaMovedTo(status: MediaStatus.parse(action).label),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: tr.commonUndo,
            onPressed: () => unawaited(model.undo().catchError((Object _) {})),
          ),
        ),
      );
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
          ].where((group) => group.$2.isNotEmpty).toList()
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
          ].where((group) => group.$2.isNotEmpty).toList();
    final filtering = query.isNotEmpty || tagFilter != null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                children: [
                  AppHeader(
                    title: 'MochaList',
                    padding: const EdgeInsets.fromLTRB(4, 2, 0, 14),
                    onHome: widget.onApps,
                    actions: [
                      PebbleButton(
                        tooltip: tr.commonTags,
                        onPressed: _tags,
                        icon: Icons.sell_outlined,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: PopupMenuButton<String>(
                          tooltip: tr.commonMore,
                          style: IconButton.styleFrom(
                            backgroundColor: sand,
                            fixedSize: const Size(42, 42),
                          ),
                          icon: const Icon(Icons.more_horiz_rounded, size: 21),
                          onSelected: (value) {
                            if (value == 'folder') widget.onDataFolder();
                            if (value == 'reload') _refresh();
                            if (value == 'undo') {
                              unawaited(model.undo().catchError((Object _) {}));
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'folder',
                              child: Text(tr.commonDataFolder),
                            ),
                            PopupMenuItem(
                              value: 'reload',
                              child: Text(tr.commonReload),
                            ),
                            PopupMenuItem(
                              value: 'undo',
                              enabled: model.canUndo,
                              child: Text(tr.commonUndo),
                            ),
                          ],
                        ),
                      ),
                      PebbleButton(
                        tooltip: tr.mediaAddEntry,
                        onPressed: () => _edit(),
                        icon: Icons.add_rounded,
                        filled: true,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: SearchField(
                          hint: tr.mediaFindAnEntry,
                          onChanged: (value) => setState(() {
                            search = value;
                          }),
                        ),
                      ),
                      const SizedBox(width: 6),
                      PopupMenuButton<String>(
                        tooltip: tr.mediaGroupEntries,
                        style: IconButton.styleFrom(
                          backgroundColor: sand,
                          fixedSize: const Size(48, 48),
                        ),
                        icon: const Icon(Icons.tune_rounded, size: 21),
                        initialValue: grouping,
                        onSelected: (value) => setState(() {
                          grouping = value;
                        }),
                        itemBuilder: (_) => [
                          CheckedPopupMenuItem(
                            value: 'status',
                            checked: grouping == 'status',
                            child: Text(tr.mediaGroupByStatus),
                          ),
                          CheckedPopupMenuItem(
                            value: 'tag',
                            checked: grouping == 'tag',
                            child: Text(tr.mediaGroupByTag),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: chipRowHeight(context),
                    child: ListView(
                      key: const ValueKey('media-tag-filter'),
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final tag in [
                          null,
                          ...model.document.tags.where(
                            (tag) =>
                                !tag.archived ||
                                tag.id == tagFilter ||
                                model.document.entries.any(
                                  (entry) => entry.tagId == tag.id,
                                ),
                          ),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(tag?.name ?? tr.mediaEverything),
                              selected: tagFilter == tag?.id,
                              showCheckmark: false,
                              selectedColor: burgundy,
                              labelStyle: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: tagFilter == tag?.id ? onPrimary : ink,
                              ),
                              onSelected: (_) => setState(() {
                                tagFilter = tag?.id;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (model.error != null)
                    ErrorBanner(
                      message: model.error!,
                      actionLabel: tr.commonReload,
                      onAction: _refresh,
                    ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: groups.isEmpty
                        ? filtering
                              ? EmptyState(
                                  icon: Icons.search_off,
                                  title: tr.mediaNothingMatches,
                                  detail: tr.mediaSearchHelp,
                                )
                              : EmptyState(
                                  icon: Icons.local_library_outlined,
                                  title: tr.mediaYourListIsEmpty,
                                  detail: tr.mediaAddSomethingYouDLikeTo,
                                  action: FilledButton.icon(
                                    onPressed: () => _edit(),
                                    icon: const Icon(Icons.add, size: 18),
                                    label: Text(tr.mediaAddEntry),
                                  ),
                                )
                        : ListView(
                            children: [
                              for (final group in groups) ...[
                                SectionLabel(
                                  group.$1,
                                  trailing: '${group.$2.length}',
                                ),
                                for (final entry in group.$2)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _EntryCard(
                                      entry: entry,
                                      caption: grouping == 'status'
                                          ? tags[entry.tagId]?.name ??
                                                tr.mediaUntagged
                                          : entry.status.label,
                                      onTap: () => _edit(entry),
                                      onAction: (value) =>
                                          _action(entry, value),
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

/// One entry: a status pebble, the title, what it is, and its rating.
class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.caption,
    required this.onTap,
    required this.onAction,
  });
  final MediaEntry entry;
  final String caption;
  final VoidCallback onTap;
  final ValueChanged<String> onAction;

  static Map<MediaStatus, (IconData, Color)> get _look => {
    MediaStatus.planned: (Icons.bookmark_rounded, rose),
    MediaStatus.active: (Icons.play_arrow_rounded, accent),
    MediaStatus.finished: (Icons.check_rounded, burgundy),
    MediaStatus.onHold: (Icons.pause_rounded, palette.off),
    MediaStatus.dropped: (Icons.close_rounded, palette.off),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _look[entry.status]!;
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 21, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamilyFallback: cjkFonts(entry.title),
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (entry.rating != null) ...[
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: starColor,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        ratingLabel(entry.rating!),
                        style: TextStyle(
                          color: ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
                if (entry.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      entry.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, height: 1.4, color: muted),
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: tr.mediaEntryActions,
            icon: Icon(Icons.more_vert_rounded, color: muted, size: 20),
            onSelected: onAction,
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(tr.commonEdit)),
              const PopupMenuDivider(),
              PopupMenuItem(
                enabled: false,
                height: 30,
                child: Text(
                  tr.mediaMoveTo,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
              for (final status in MediaStatus.values)
                CheckedPopupMenuItem(
                  value: status.id,
                  checked: status == entry.status,
                  child: Text(status.label),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: Text(tr.commonDelete, style: TextStyle(color: danger)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A labelled row of choices, all visible at once: one tap picks one.
class _ChipGroup<T> extends StatelessWidget {
  const _ChipGroup({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: muted,
          ),
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in options.entries)
            ChoiceChip(
              label: Text(option.value),
              selected: option.key == value,
              showCheckmark: false,
              selectedColor: burgundy,
              labelStyle: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: option.key == value ? onPrimary : ink,
              ),
              onSelected: onChanged == null
                  ? null
                  : (_) => onChanged!(option.key),
            ),
        ],
      ),
    ],
  );
}

/// Stars in a dusty gold that sits with the Desert Rose palette.
const starColor = Color(0xffc49a5a);

String ratingLabel(double rating) => rating == rating.roundToDouble()
    ? '${rating.toInt()}'
    : rating.toStringAsFixed(1);

/// Five stars rated in half steps: tap a star's left half for a half star,
/// its right half for a whole one, or slide a finger along the row.
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.halfSteps,
    required this.onChanged,
    this.starSize = 34,
  });

  /// 0–10, or null when unrated.
  final int? halfSteps;
  final ValueChanged<int>? onChanged;
  final double starSize;

  void _at(double dx) {
    final steps = (dx / starSize * 2).ceil().clamp(1, 10);
    onChanged?.call(steps);
  }

  @override
  Widget build(BuildContext context) {
    final value = halfSteps ?? 0;
    return Semantics(
      label: tr.mediaRating,
      value: halfSteps == null
          ? tr.mediaUnrated
          : tr.mediaOutOf5(rating: ratingLabel(value / 2)),
      increasedValue: tr.mediaOutOf5(
        rating: ratingLabel((value + 1).clamp(1, 10) / 2),
      ),
      decreasedValue: tr.mediaOutOf5(
        rating: ratingLabel((value - 1).clamp(1, 10) / 2),
      ),
      onIncrease: onChanged == null
          ? null
          : () => onChanged!((value + 1).clamp(1, 10)),
      onDecrease: onChanged == null
          ? null
          : () => onChanged!((value - 1).clamp(1, 10)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onChanged == null ? null : (d) => _at(d.localPosition.dx),
        onHorizontalDragStart: onChanged == null
            ? null
            : (d) => _at(d.localPosition.dx),
        onHorizontalDragUpdate: onChanged == null
            ? null
            : (d) => _at(d.localPosition.dx),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              SizedBox(
                width: starSize,
                height: starSize,
                child: Icon(
                  value >= i * 2
                      ? Icons.star_rounded
                      : value == i * 2 - 1
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded,
                  size: starSize,
                  color: starColor,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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
        error = tr.mediaEnterATitleAndChooseA;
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
          error = describeError(e);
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
    title: Text(widget.entry == null ? tr.mediaAddEntry : tr.mediaEditEntry),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('media-title'),
              controller: title,
              autofocus: widget.entry == null,
              maxLength: 300,
              inputFormatters: const [StoredLength(300)],
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: tr.commonTitle,
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),
            _ChipGroup<String>(
              key: const ValueKey('media-tag'),
              label: tr.commonTag,
              value: tagId,
              options: {
                for (final tag in widget.controller.document.tags)
                  if (!tag.archived || tag.id == tagId) tag.id: tag.name,
              },
              onChanged: saving
                  ? null
                  : (value) => setState(() {
                      tagId = value;
                    }),
            ),
            const SizedBox(height: 14),
            _ChipGroup<MediaStatus>(
              key: const ValueKey('media-status'),
              label: tr.commonStatus,
              value: status,
              options: {
                for (final value in MediaStatus.values) value: value.label,
              },
              onChanged: saving
                  ? null
                  : (value) => setState(() {
                      status = value;
                    }),
            ),
            const SizedBox(height: 18),
            InputDecorator(
              decoration: InputDecoration(
                labelText: rating == null
                    ? tr.mediaRatingTapOrSlide
                    : tr.mediaRating5(rating: ratingLabel(rating! / 2)),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                contentPadding: const EdgeInsets.fromLTRB(10, 12, 0, 6),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: StarRating(
                        key: const ValueKey('media-rating'),
                        halfSteps: rating,
                        onChanged: saving
                            ? null
                            : (value) => setState(() {
                                rating = value;
                              }),
                      ),
                    ),
                  ),
                  if (rating != null)
                    IconButton(
                      tooltip: tr.mediaClearRating,
                      onPressed: saving
                          ? null
                          : () => setState(() {
                              rating = null;
                            }),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('media-description'),
              controller: description,
              minLines: 2,
              maxLines: 5,
              maxLength: 10000,
              inputFormatters: const [StoredLength(10000)],
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr.commonNotes,
                alignLabelWithHint: true,
                counterText: '',
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error!,
                  style: TextStyle(color: danger, fontSize: 12.5),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: Text(tr.commonCancel),
      ),
      FilledButton(
        onPressed: saving ? null : _save,
        child: Text(tr.commonSave),
      ),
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
                  Expanded(
                    child: Text(
                      tr.commonTags,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: tr.commonAddTag,
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(top: 2, bottom: 8),
                  child: Text(
                    tr.mediaTapATagToRenameIt,
                    style: TextStyle(fontSize: 12.5, height: 1.4, color: muted),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final tag in controller.document.tags)
                      ListTile(
                        contentPadding: const EdgeInsets.only(left: 4),
                        title: Text(
                          tag.name,
                          style: TextStyle(color: tag.archived ? muted : ink),
                        ),
                        subtitle: tag.archived ? Text(tr.commonArchived) : null,
                        onTap: () => _edit(context, tag),
                        trailing: IconButton(
                          tooltip: tag.archived
                              ? tr.commonRestoreTag
                              : tr.commonArchiveTag,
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
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(describeError(e))),
                                );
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
    title: Text(widget.tag == null ? tr.commonAddTag : tr.commonEditTag),
    content: TextField(
      key: const ValueKey('media-tag-name'),
      controller: name,
      autofocus: true,
      maxLength: 80,
      inputFormatters: const [StoredLength(80)],
      decoration: InputDecoration(
        labelText: tr.commonName,
        errorText: error,
        counterText: '',
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: Text(tr.commonCancel),
      ),
      FilledButton(
        onPressed: saving
            ? null
            : () async {
                if (name.text.trim().isEmpty) {
                  setState(() {
                    error = tr.commonEnterAName;
                  });
                  return;
                }
                if (widget.controller.document.tags.any(
                  (tag) =>
                      tag.id != widget.tag?.id &&
                      tag.name.toLowerCase() == name.text.trim().toLowerCase(),
                )) {
                  setState(() {
                    error = tr.commonATagWithThisNameAlready;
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
                      error = describeError(e);
                      saving = false;
                    });
                  }
                }
              },
        child: Text(tr.commonSave),
      ),
    ],
  );
}
