import 'dart:convert';
import '../../model.dart' show newId;
import '../../l10n/l10n.dart';

enum MediaStatus {
  planned('planned'),
  active('in_progress'),
  finished('finished'),
  onHold('on_hold'),
  dropped('dropped');

  const MediaStatus(this.id);

  String get label => switch (this) {
    planned => tr.mediaWishList,
    active => tr.mediaInProgress,
    finished => tr.mediaFinished,
    onHold => tr.mediaOnHold,
    dropped => tr.mediaDropped,
  };
  final String id;
  static MediaStatus parse(Object? id) =>
      values.firstWhere((status) => status.id == id);
}

class MediaTag {
  const MediaTag({
    required this.id,
    required this.name,
    this.archived = false,
    this.extra = const {},
  });
  final String id, name;
  final bool archived;
  final Map<String, dynamic> extra;
  Map<String, dynamic> toJson() => {
    ...extra,
    'id': id,
    'name': name,
    'archived': archived,
  };
  factory MediaTag.fromJson(Map<String, dynamic> value) {
    final tag = MediaTag(
      id: value['id'] as String,
      name: value['name'] as String,
      archived: value['archived'] as bool? ?? false,
      extra: Map.of(value),
    );
    if (tag.id.isEmpty || tag.name.trim().isEmpty || tag.name.length > 80) {
      throw FormatException(tr.mediaInvalidTag);
    }
    return tag;
  }
}

class MediaEntry {
  const MediaEntry({
    required this.id,
    required this.title,
    required this.description,
    required this.tagId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.rating,
    this.extra = const {},
  });
  final String id, title, description, tagId, createdAt, updatedAt;
  final MediaStatus status;
  final double? rating;
  final Map<String, dynamic> extra;
  Map<String, dynamic> toJson() => {
    ...extra,
    'id': id,
    'title': title,
    'description': description,
    'tagId': tagId,
    'status': status.id,
    'rating': rating,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
  factory MediaEntry.fromJson(Map<String, dynamic> value) {
    final entry = MediaEntry(
      id: value['id'] as String,
      title: value['title'] as String,
      description: value['description'] as String? ?? '',
      tagId: value['tagId'] as String,
      status: MediaStatus.parse(value['status']),
      rating: (value['rating'] as num?)?.toDouble(),
      createdAt: value['createdAt'] as String,
      updatedAt: value['updatedAt'] as String,
      extra: Map.of(value),
    );
    if (entry.id.isEmpty ||
        entry.title.trim().isEmpty ||
        entry.title.length > 300 ||
        entry.description.length > 10000 ||
        DateTime.tryParse(entry.createdAt) == null ||
        DateTime.tryParse(entry.updatedAt) == null ||
        (entry.rating != null &&
            (!entry.rating!.isFinite ||
                entry.rating! < 0 ||
                entry.rating! > 5 ||
                entry.rating! * 2 != (entry.rating! * 2).round()))) {
      throw FormatException(tr.daymarkInvalidEntry);
    }
    return entry;
  }
}

class MediaDocument {
  const MediaDocument({
    required this.tags,
    required this.entries,
    this.extra = const {},
  });
  final List<MediaTag> tags;
  final List<MediaEntry> entries;
  final Map<String, dynamic> extra;
  static const schema = 1;
  factory MediaDocument.empty() => MediaDocument(
    tags: [
      // Named once, in the language of the day; then they are the person's own.
      for (final pair in {
        'book': tr.mediaBook,
        'play': tr.mediaPlay,
        'stage-show': tr.mediaStageShow,
        'musical': tr.mediaMusical,
        'film': tr.mediaFilm,
        'anime': tr.mediaAnime,
        'tv-drama': tr.mediaTVDrama,
        'other': tr.mediaOther,
      }.entries)
        MediaTag(id: pair.key, name: pair.value),
    ],
    entries: [],
  );
  MediaDocument copyWith({List<MediaTag>? tags, List<MediaEntry>? entries}) =>
      MediaDocument(
        tags: tags ?? this.tags,
        entries: entries ?? this.entries,
        extra: extra,
      );
  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert({...extra, 'schema': schema, 'app': 'media_log', 'revision': newId(), 'tags': tags.map((tag) => tag.toJson()).toList(), 'entries': entries.map((entry) => entry.toJson()).toList()})}\n';
  factory MediaDocument.decode(String source) {
    try {
      final Map<String, dynamic> value;
      try {
        value = jsonDecode(
          source.startsWith('\uFEFF') ? source.substring(1) : source,
        );
      } on FormatException {
        throw FormatException(tr.mediaCannotReadMochaListDataTheFile);
      }
      if (value['app'] != 'media_log' || value['schema'] != schema) {
        throw FormatException(tr.mediaUpdateCalicoToOpenThisMochaList);
      }
      final tags = (value['tags'] as List)
          .map(
            (row) => MediaTag.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList();
      final entries = (value['entries'] as List)
          .map(
            (row) => MediaEntry.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList();
      if (tags.map((tag) => tag.id).toSet().length != tags.length ||
          entries.map((entry) => entry.id).toSet().length != entries.length ||
          entries.any((entry) => !tags.any((tag) => tag.id == entry.tagId))) {
        throw FormatException(tr.mediaInvalidOrDuplicateIdentifiers);
      }
      return MediaDocument(tags: tags, entries: entries, extra: Map.of(value));
    } on FormatException {
      rethrow;
    } catch (_) {
      throw FormatException(tr.mediaCannotReadMochaListDataTheFile);
    }
  }
}
