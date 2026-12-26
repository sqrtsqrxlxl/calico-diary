import 'package:calico/emoji_data.dart';
import 'package:calico/emoji_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every emoji is one character and listed once', () {
    final all = [
      for (final group in emojiGroups.values)
        for (final line in group.trim().split('\n')) line.split(' ').first,
    ];
    expect(all.length, greaterThan(1300));
    expect(all.toSet().length, all.length);
    expect(all.where((emoji) => emoji.characters.length != 1), isEmpty);
  });

  test('search finds emoji by the words people use', () {
    for (final (word, emoji) in [
      ('birthday', '🎂'),
      ('gym', '💪'),
      ('running', '🏃'),
      ('laundry', '🧺'),
      ('Red HEART', '❤️'),
      ('dent', '🦷'),
      ('🐸', '🐸'),
    ]) {
      expect(searchEmoji(word), contains(emoji), reason: word);
    }
    expect(searchEmoji('cat').first, isNot('🎓'));
    expect(searchEmoji('zzz'), isEmpty);
  });
}
