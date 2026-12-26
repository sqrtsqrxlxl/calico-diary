import 'dart:convert';

import 'package:flutter/widgets.dart' show StringCharacters;

/// Every set of lines this version knows how to earn, with what each may say.
const _known = {
  'task_moves': {'title', 'm'},
  'task_names': {'title', 'r'},
  'task_return': {'title'},
  'task_stars': {'n'},
  'media_range': {'n', 'd'},
  'media_drop': {'drop', 'finish'},
  'media_burst': {'b'},
  'tag_run': {'tag', 'time', 'd'},
  'sleep_range': {'mean', 'low', 'high'},
  'sleep_books': {'a', 'b'},
  'date_pile': {'date', 'k'},
  'day_100': {'title'},
  'last_regular': {'title', 'weekday'},
  'last_return': {'title', 'g'},
  'tally_zero': {'counter', 'n'},
  'tally_undo': {'counter', 'gross', 'net'},
  'meigen_repeat': {'quote', 'd'},
  'meigen_last': {'date'},
  'meigen_clock': {'k'},
  'quiet_four': <String>{},
  'tally_zero.short': {'counter'},
  'tally_zero.long': {'counter'},
  'meigen_last.long': {'date'},
  'quiet': <String>{},
};

class Variant {
  const Variant(this.id, this.text);
  final String id, text;
}

final _slot = RegExp(r'\{([^{}]*)\}');

/// The authored lines. Data only: a line is text with named gaps in it.
class CopyPack {
  const CopyPack._(this.locale, this.sets);
  final String locale;
  final Map<String, List<Variant>> sets;

  factory CopyPack.decode(String source) {
    Never bad(String what) => throw FormatException('Copy pack: $what');
    final value = jsonDecode(source);
    if (value is! Map || value['schema'] != 1 || value['locale'] != 'en-GB') {
      bad('unsupported');
    }
    final sets = value['sets'];
    if (sets is! Map ||
        value.length != 3 ||
        sets.length != _known.length ||
        !sets.keys.every(_known.containsKey)) {
      bad('unexpected keys');
    }
    final result = <String, List<Variant>>{};
    final seen = <String>{};
    for (final entry in sets.entries) {
      final set = entry.value;
      if (set is! Map || set.length != 2) bad('${entry.key} is malformed');
      final fields = set['fields'], variants = set['variants'];
      if (fields is! List ||
          variants is! List ||
          variants.isEmpty ||
          fields.length != _known[entry.key]!.length ||
          !_known[entry.key]!.containsAll(fields)) {
        bad('${entry.key} has unexpected fields');
      }
      result[entry.key as String] = [
        for (final row in variants)
          if (row is Map &&
              row.length == 2 &&
              row['id'] is String &&
              row['text'] is String &&
              (row['id'] as String).startsWith('${entry.key}.') &&
              seen.add(row['id'] as String) &&
              _slot
                  .allMatches(row['text'] as String)
                  .every((m) => fields.contains(m[1])))
            Variant(row['id'] as String, row['text'] as String)
          else
            bad('${entry.key} has an invalid line'),
      ];
    }
    return CopyPack._(value['locale'] as String, result);
  }
}

/// [template] with its gaps filled once. What goes in is never read again, so
/// a task called "{n}" stays "{n}". Null when something is missing.
String? fill(String template, Map<String, String> fields) {
  var complete = true;
  final text = template.replaceAllMapped(_slot, (match) {
    final value = fields[match[1]];
    if (value == null || value.trim().isEmpty) complete = false;
    return value ?? '';
  });
  // What is left once the gaps are out must not look like one.
  if (template.replaceAll(_slot, '').contains(RegExp('[{}]'))) return null;
  return complete ? text : null;
}

String _plain(String text) => text
    .replaceAll(
      RegExp(
        '[\u0000-\u001f\u007f-\u009f\u2028\u2029\u200e\u200f\u202a-\u202e'
        '\u2066-\u2069]',
      ),
      ' ',
    )
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// A name somebody typed, in quotation marks, on one line and of a length a
/// headline can carry.
String quotedName(String name) {
  var text = _plain(name).replaceAll('“', '‘').replaceAll('”', '’');
  if (text.isEmpty) return '';
  if (text.characters.length > 80) {
    text = '${text.characters.take(79).toString().trimRight()}…';
  }
  return '“$text”';
}

/// A saved line word for word, or nothing if it is too long to print whole.
String quotedLine(String line) {
  final text = _plain(line);
  return text.isEmpty || text.characters.length > 200 ? '' : '“$text”';
}

/// Lines that only read well in the plural.
const _pluralOnly = {'media_range.3', 'media_range.5', 'media_range.7'};
bool suits(Variant variant, Map<String, String> fields) =>
    fields['d'] != '1' || !_pluralOnly.contains(variant.id);
