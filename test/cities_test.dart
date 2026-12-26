import 'package:calico/cities.dart';
import 'package:calico/journey.dart';
import 'package:calico/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final winter = wallSlot(DateTime(2026, 12, 26), 24);
  final summer = wallSlot(DateTime(2026, 7, 1), 24);

  test('every city has a time zone, once', () {
    for (final city in cities) {
      expect(city.at(winter).offset.abs(), lessThanOrEqualTo(14 * 60));
    }
    expect(cities.map((c) => c.name).toSet().length, cities.length);
  });

  test('offsets follow summer time', () {
    int at(String name, int wall) => cityNamed(name)!.at(wall).offset;
    expect(at('London', winter), 0);
    expect(at('London', summer), 60);
    expect(at('Los Angeles', winter), -480);
    expect(at('Kathmandu', winter), 345);
    expect(at('Adelaide', winter), 630);
    expect(at('Tokyo', summer), 540);
  });

  test('found by any of its names, without accents', () {
    List<String> find(String query) => [
      for (final city in cities)
        if (city.matches(query)) city.name,
    ];
    expect(find('sao'), ['São Paulo']);
    expect(find('東京'), ['Tokyo']);
    expect(find('new york'), ['New York']);
    expect(find('稚内'), isEmpty);
  });

  test('labels', () {
    expect(utcLabel(345), 'UTC+5:45');
    expect(utcLabel(-480), 'UTC−8');
    expect(differenceLabel(-480), '−8 h');
    expect(differenceLabel(345), '+5 h 45 min');
    expect(differenceLabel(0), '0 h');
    deviceZone = 'Europe/London';
    expect(devicePlace(winter).name, 'London');
    setLanguage(Language.japanese);
    expect(placeLabel(devicePlace(winter)), 'ロンドン');
    setLanguage(Language.english);
    deviceZone = null;
    expect(devicePlace(winter).name, isEmpty);
  });
}
