import 'package:flutter/material.dart';
import 'emoji_data.dart';
import 'theme.dart';

typedef _Emoji = ({String emoji, String words});

final Map<String, List<_Emoji>> _groups = {
  for (final MapEntry(:key, :value) in emojiGroups.entries)
    key: [
      for (final line in value.trim().split('\n'))
        (
          emoji: line.substring(0, line.indexOf(' ')),
          words: line.substring(line.indexOf(' ') + 1),
        ),
    ],
};

/// The emoji found by every word of [query], best matches first.
List<String> searchEmoji(String query) {
  final wanted = query.toLowerCase().trim().split(RegExp(r'\s+'));
  final found = <String>[], partly = <String>[];
  for (final (:emoji, :words) in _groups.values.expand((group) => group)) {
    final own = words.split(' ');
    if (emoji == query.trim() || wanted.every(own.contains)) {
      found.add(emoji);
    } else if (wanted.every((w) => own.any((word) => word.startsWith(w)))) {
      partly.add(emoji);
    }
  }
  return [...found, ...partly];
}

/// Opens the emoji to choose from. Gives the one tapped, an empty string for
/// none, or null when it was closed without choosing.
Future<String?> pickEmoji(BuildContext context, String current) =>
    showDialog<String>(
      context: context,
      builder: (_) => _EmojiPicker(current: current),
    );

String _groupLabel(String group) => switch (group) {
  'Smileys' => tr.emojiSmileys,
  'People' => tr.emojiPeople,
  'Animals and nature' => tr.emojiNature,
  'Food and drink' => tr.emojiFood,
  'Places and weather' => tr.emojiPlaces,
  'Activities' => tr.emojiActivities,
  'Objects' => tr.emojiObjects,
  _ => tr.emojiSymbols,
};

class _EmojiPicker extends StatefulWidget {
  const _EmojiPicker({required this.current});
  final String current;
  @override
  State<_EmojiPicker> createState() => _EmojiPickerState();
}

class _EmojiPickerState extends State<_EmojiPicker> {
  static const _icons = [
    Icons.emoji_emotions_outlined,
    Icons.back_hand_outlined,
    Icons.pets_rounded,
    Icons.restaurant_rounded,
    Icons.flight_rounded,
    Icons.celebration_outlined,
    Icons.lightbulb_outline_rounded,
    Icons.tag_rounded,
  ];
  late int group = _groupOf(widget.current);
  String query = '';

  static int _groupOf(String emoji) {
    final at = _groups.values.toList().indexWhere(
      (group) => group.any((e) => e.emoji == emoji),
    );
    return at < 0 ? 0 : at;
  }

  @override
  Widget build(BuildContext context) {
    final searching = query.trim().isNotEmpty;
    final name = _groups.keys.elementAt(group);
    final shown = searching
        ? searchEmoji(query)
        : [for (final e in _groups[name]!) e.emoji];
    return AlertDialog(
      title: Text(tr.emojiChoose),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      content: SizedBox(
        width: 420,
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchField(
              hint: tr.emojiSearch,
              onChanged: (value) => setState(() => query = value),
            ),
            const SizedBox(height: 10),
            if (!searching)
              Row(
                children: [
                  for (final (i, label) in _groups.keys.indexed)
                    Expanded(
                      child: IconButton(
                        tooltip: _groupLabel(label),
                        isSelected: i == group,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minHeight: 40),
                        style: IconButton.styleFrom(
                          backgroundColor: i == group ? burgundy : null,
                          foregroundColor: i == group ? onPrimary : muted,
                        ),
                        icon: Icon(_icons[i], size: 20),
                        onPressed: () => setState(() => group = i),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Expanded(
              child: shown.isEmpty
                  ? Center(
                      child: Text(
                        tr.emojiNoneFound,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: muted,
                        ),
                      ),
                    )
                  : GridView.builder(
                      // Each group and search starts at its top.
                      key: ValueKey(searching ? query : name),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 50,
                          ),
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _Cell(
                        emoji: shown[i],
                        selected: shown[i] == widget.current,
                      ),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.current.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(tr.emojiNone),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr.commonCancel),
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.emoji, required this.selected});
  final String emoji;
  final bool selected;
  @override
  Widget build(BuildContext context) => Material(
    color: selected ? roseWash : Colors.transparent,
    borderRadius: BorderRadius.circular(14),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.pop(context, emoji),
      child: Center(
        // The size of the cell, not of the text around it.
        child: Text(
          emoji,
          textScaler: TextScaler.noScaling,
          style: TextStyle(fontSize: 27, height: 1.2, color: ink),
        ),
      ),
    ),
  );
}

/// Shows the chosen emoji and opens the picker.
class EmojiButton extends StatelessWidget {
  const EmojiButton({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () async {
      final next = await pickEmoji(context, value);
      if (next != null && context.mounted) onChanged(next);
    },
    icon: value.isEmpty
        ? const Icon(Icons.add_reaction_outlined, size: 19)
        : Text(
            value,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(fontSize: 20, height: 1.1),
          ),
    label: Text(tr.daymarkEmoji),
  );
}
