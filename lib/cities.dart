import 'package:flutter/services.dart';
import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import 'journey.dart';
import 'l10n/l10n.dart';
import 'portable.dart' show storageChannel;

/// A city to travel to. Files hold the English name, so that they do not
/// depend on the language, and the offset on the day.
class City {
  const City(this.name, this.chinese, this.japanese, this.zone);
  final String name, chinese, japanese;

  /// Its name in the IANA time zone database.
  final String zone;

  String get label => switch (language) {
    Language.english => name,
    Language.chinese => chinese,
    Language.japanese => japanese,
  };

  Place at(int wall) => Place(zoneOffset(zone, wall), name: name, zone: zone);

  bool matches(String query) {
    final wanted = _plain(query);
    return wanted.isEmpty ||
        [name, chinese, japanese].any((text) => _plain(text).contains(wanted));
  }
}

/// Without accents or punctuation, so that "sao" finds "São Paulo".
String _plain(String text) => text
    .toLowerCase()
    .replaceAll('ã', 'a')
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll(RegExp("[\\s'’.-]"), '');

bool _loaded = false;

/// Minutes ahead of UTC in [zone] when the clocks there show [wall].
int zoneOffset(String zone, int wall) {
  if (!_loaded) {
    data.initializeTimeZones();
    _loaded = true;
  }
  final time = DateTime.fromMillisecondsSinceEpoch(
    wall * 30 * Duration.millisecondsPerMinute,
    isUtc: true,
  );
  return tz.TZDateTime(
    tz.getLocation(zone),
    time.year,
    time.month,
    time.day,
    time.hour,
    time.minute,
  ).timeZoneOffset.inMinutes;
}

/// "UTC+5:45", "UTC−8".
String utcLabel(int offset) {
  final minutes = offset.abs() % 60;
  return 'UTC${offset < 0 ? '−' : '+'}${offset.abs() ~/ 60}'
      '${minutes == 0 ? '' : ':${'$minutes'.padLeft(2, '0')}'}';
}

/// "−8 h", "+5 h 45 min", "0 h".
String differenceLabel(int minutes) {
  final h = tr.sharedH(hours: '${minutes.abs() ~/ 60}'), m = minutes.abs() % 60;
  return '${minutes < 0
          ? '−'
          : minutes > 0
          ? '+'
          : ''}'
      '${m == 0 ? h : tr.travelHoursMinutes(hours: h, minutes: m)}';
}

City? cityNamed(String name) =>
    cities.where((city) => city.name == name).firstOrNull;

String placeLabel(Place place) => place.name.isEmpty
    ? utcLabel(place.offset)
    : cityNamed(place.name)?.label ?? place.name;

/// [place] with its clock as it is at [wall], in case summer time has begun or
/// ended since.
Place placeOn(Place place, int wall) {
  if (place.zone == null) return place;
  try {
    return Place(
      zoneOffset(place.zone!, wall),
      name: place.name,
      zone: place.zone,
    );
  } on tz.LocationNotFoundException {
    return place;
  }
}

/// "London, UTC+0"
String zoneLabel(Place place) => place.name.isEmpty
    ? utcLabel(place.offset)
    : tr.travelInZone(place: placeLabel(place), zone: utcLabel(place.offset));

/// The time zone the device is set to, when it says so. Read once at the
/// start and again each time calico is returned to.
String? deviceZone;

Future<void> readDeviceZone() async {
  try {
    deviceZone = await storageChannel.invokeMethod<String>('timeZone');
  } on MissingPluginException {
    // Windows has names of its own for the zones.
    deviceZone = _windows[DateTime.now().timeZoneName];
  } on PlatformException {
    deviceZone = null;
  }
}

const _windows = {
  'GMT Standard Time': 'Europe/London',
  'GMT Daylight Time': 'Europe/London',
  'British Summer Time': 'Europe/London',
  'Tokyo Standard Time': 'Asia/Tokyo',
  'China Standard Time': 'Asia/Shanghai',
  'Taipei Standard Time': 'Asia/Taipei',
  'Singapore Standard Time': 'Asia/Singapore',
  'Romance Standard Time': 'Europe/Paris',
  'Romance Daylight Time': 'Europe/Paris',
  'W. Europe Standard Time': 'Europe/Berlin',
  'W. Europe Daylight Time': 'Europe/Berlin',
  'Eastern Standard Time': 'America/New_York',
  'Eastern Daylight Time': 'America/New_York',
  'Central Standard Time': 'America/Chicago',
  'Central Daylight Time': 'America/Chicago',
  'Mountain Standard Time': 'America/Denver',
  'Mountain Daylight Time': 'America/Denver',
  'Pacific Standard Time': 'America/Los_Angeles',
  'Pacific Daylight Time': 'America/Los_Angeles',
};

/// Each zone's best-known city, where the alphabet would pick another.
const _leading = {
  'London',
  'Tokyo',
  'Shanghai',
  'Paris',
  'Berlin',
  'New York',
  'Chicago',
  'Los Angeles',
  'Dubai',
  'Rome',
  'Madrid',
  'Seoul',
  'Lisbon',
  'Auckland',
  'Toronto',
  'Johannesburg',
  'Delhi',
  'Zurich',
  'Karachi',
};

/// Where the device's clock says it is.
Place devicePlace(int wall) {
  final zone = deviceZone;
  final here = cities.where((city) => city.zone == zone);
  final city =
      here.where((city) => _leading.contains(city.name)).firstOrNull ??
      here.firstOrNull;
  if (city != null) return city.at(wall);
  final time = DateTime.fromMillisecondsSinceEpoch(
    wall * 30 * Duration.millisecondsPerMinute,
    isUtc: true,
  );
  return Place(
    DateTime(
      time.year,
      time.month,
      time.day,
      time.hour,
      time.minute,
    ).timeZoneOffset.inMinutes,
  );
}

const cities = <City>[
  City('Abu Dhabi', '阿布扎比', 'アブダビ', 'Asia/Dubai'),
  City('Accra', '阿克拉', 'アクラ', 'Africa/Accra'),
  City('Addis Ababa', '亚的斯亚贝巴', 'アディスアベバ', 'Africa/Addis_Ababa'),
  City('Adelaide', '阿德莱德', 'アデレード', 'Australia/Adelaide'),
  City('Almaty', '阿拉木图', 'アルマトイ', 'Asia/Almaty'),
  City('Amsterdam', '阿姆斯特丹', 'アムステルダム', 'Europe/Amsterdam'),
  City('Anchorage', '安克雷奇', 'アンカレッジ', 'America/Anchorage'),
  City('Athens', '雅典', 'アテネ', 'Europe/Athens'),
  City('Atlanta', '亚特兰大', 'アトランタ', 'America/New_York'),
  City('Auckland', '奥克兰', 'オークランド', 'Pacific/Auckland'),
  City('Baghdad', '巴格达', 'バグダッド', 'Asia/Baghdad'),
  City('Baku', '巴库', 'バクー', 'Asia/Baku'),
  City('Bali', '巴厘岛', 'バリ島', 'Asia/Makassar'),
  City('Bangkok', '曼谷', 'バンコク', 'Asia/Bangkok'),
  City('Barcelona', '巴塞罗那', 'バルセロナ', 'Europe/Madrid'),
  City('Beijing', '北京', '北京', 'Asia/Shanghai'),
  City('Beirut', '贝鲁特', 'ベイルート', 'Asia/Beirut'),
  City('Belfast', '贝尔法斯特', 'ベルファスト', 'Europe/London'),
  City('Belgrade', '贝尔格莱德', 'ベオグラード', 'Europe/Belgrade'),
  City('Bengaluru', '班加罗尔', 'ベンガルール', 'Asia/Kolkata'),
  City('Berlin', '柏林', 'ベルリン', 'Europe/Berlin'),
  City('Birmingham', '伯明翰', 'バーミンガム', 'Europe/London'),
  City('Bogotá', '波哥大', 'ボゴタ', 'America/Bogota'),
  City('Boston', '波士顿', 'ボストン', 'America/New_York'),
  City('Brisbane', '布里斯班', 'ブリスベン', 'Australia/Brisbane'),
  City('Brussels', '布鲁塞尔', 'ブリュッセル', 'Europe/Brussels'),
  City('Bucharest', '布加勒斯特', 'ブカレスト', 'Europe/Bucharest'),
  City('Budapest', '布达佩斯', 'ブダペスト', 'Europe/Budapest'),
  City('Buenos Aires', '布宜诺斯艾利斯', 'ブエノスアイレス', 'America/Argentina/Buenos_Aires'),
  City('Busan', '釜山', '釜山', 'Asia/Seoul'),
  City('Cairo', '开罗', 'カイロ', 'Africa/Cairo'),
  City('Calgary', '卡尔加里', 'カルガリー', 'America/Edmonton'),
  City('Cape Town', '开普敦', 'ケープタウン', 'Africa/Johannesburg'),
  City('Casablanca', '卡萨布兰卡', 'カサブランカ', 'Africa/Casablanca'),
  City('Chengdu', '成都', '成都', 'Asia/Shanghai'),
  City('Chicago', '芝加哥', 'シカゴ', 'America/Chicago'),
  City('Chongqing', '重庆', '重慶', 'Asia/Shanghai'),
  City('Christchurch', '基督城', 'クライストチャーチ', 'Pacific/Auckland'),
  City('Colombo', '科伦坡', 'コロンボ', 'Asia/Colombo'),
  City('Copenhagen', '哥本哈根', 'コペンハーゲン', 'Europe/Copenhagen'),
  City('Dallas', '达拉斯', 'ダラス', 'America/Chicago'),
  City('Darwin', '达尔文', 'ダーウィン', 'Australia/Darwin'),
  City('Delhi', '德里', 'デリー', 'Asia/Kolkata'),
  City('Denver', '丹佛', 'デンバー', 'America/Denver'),
  City('Dhaka', '达卡', 'ダッカ', 'Asia/Dhaka'),
  City('Doha', '多哈', 'ドーハ', 'Asia/Qatar'),
  City('Dubai', '迪拜', 'ドバイ', 'Asia/Dubai'),
  City('Dublin', '都柏林', 'ダブリン', 'Europe/Dublin'),
  City('Edinburgh', '爱丁堡', 'エディンバラ', 'Europe/London'),
  City('Faro', '法鲁', 'ファロ', 'Europe/Lisbon'),
  City('Fiji', '斐济', 'フィジー', 'Pacific/Fiji'),
  City('Frankfurt', '法兰克福', 'フランクフルト', 'Europe/Berlin'),
  City('Fukuoka', '福冈', '福岡', 'Asia/Tokyo'),
  City('Geneva', '日内瓦', 'ジュネーブ', 'Europe/Zurich'),
  City('Glasgow', '格拉斯哥', 'グラスゴー', 'Europe/London'),
  City('Guam', '关岛', 'グアム', 'Pacific/Guam'),
  City('Guangzhou', '广州', '広州', 'Asia/Shanghai'),
  City('Hamburg', '汉堡', 'ハンブルク', 'Europe/Berlin'),
  City('Hangzhou', '杭州', '杭州', 'Asia/Shanghai'),
  City('Hanoi', '河内', 'ハノイ', 'Asia/Ho_Chi_Minh'),
  City('Helsinki', '赫尔辛基', 'ヘルシンキ', 'Europe/Helsinki'),
  City('Hiroshima', '广岛', '広島', 'Asia/Tokyo'),
  City('Ho Chi Minh City', '胡志明市', 'ホーチミン', 'Asia/Ho_Chi_Minh'),
  City('Hong Kong', '香港', '香港', 'Asia/Hong_Kong'),
  City('Honolulu', '檀香山', 'ホノルル', 'Pacific/Honolulu'),
  City('Houston', '休斯敦', 'ヒューストン', 'America/Chicago'),
  City('Islamabad', '伊斯兰堡', 'イスラマバード', 'Asia/Karachi'),
  City('Istanbul', '伊斯坦布尔', 'イスタンブール', 'Europe/Istanbul'),
  City('Jakarta', '雅加达', 'ジャカルタ', 'Asia/Jakarta'),
  City('Jerusalem', '耶路撒冷', 'エルサレム', 'Asia/Jerusalem'),
  City('Johannesburg', '约翰内斯堡', 'ヨハネスブルグ', 'Africa/Johannesburg'),
  City('Kabul', '喀布尔', 'カブール', 'Asia/Kabul'),
  City('Kagoshima', '鹿儿岛', '鹿児島', 'Asia/Tokyo'),
  City('Karachi', '卡拉奇', 'カラチ', 'Asia/Karachi'),
  City('Kathmandu', '加德满都', 'カトマンズ', 'Asia/Kathmandu'),
  City('Kuala Lumpur', '吉隆坡', 'クアラルンプール', 'Asia/Kuala_Lumpur'),
  City('Kyiv', '基辅', 'キーウ', 'Europe/Kyiv'),
  City('Kyoto', '京都', '京都', 'Asia/Tokyo'),
  City('Lagos', '拉各斯', 'ラゴス', 'Africa/Lagos'),
  City('Las Vegas', '拉斯维加斯', 'ラスベガス', 'America/Los_Angeles'),
  City('Lima', '利马', 'リマ', 'America/Lima'),
  City('Lisbon', '里斯本', 'リスボン', 'Europe/Lisbon'),
  City('London', '伦敦', 'ロンドン', 'Europe/London'),
  City('Los Angeles', '洛杉矶', 'ロサンゼルス', 'America/Los_Angeles'),
  City('Luxembourg', '卢森堡', 'ルクセンブルク', 'Europe/Luxembourg'),
  City('Lyon', '里昂', 'リヨン', 'Europe/Paris'),
  City('Macau', '澳门', 'マカオ', 'Asia/Macau'),
  City('Madrid', '马德里', 'マドリード', 'Europe/Madrid'),
  City('Malé', '马累', 'マレ', 'Indian/Maldives'),
  City('Manchester', '曼彻斯特', 'マンチェスター', 'Europe/London'),
  City('Manila', '马尼拉', 'マニラ', 'Asia/Manila'),
  City('Marrakesh', '马拉喀什', 'マラケシュ', 'Africa/Casablanca'),
  City('Mauritius', '毛里求斯', 'モーリシャス', 'Indian/Mauritius'),
  City('Melbourne', '墨尔本', 'メルボルン', 'Australia/Melbourne'),
  City('Mexico City', '墨西哥城', 'メキシコシティ', 'America/Mexico_City'),
  City('Miami', '迈阿密', 'マイアミ', 'America/New_York'),
  City('Milan', '米兰', 'ミラノ', 'Europe/Rome'),
  City('Montreal', '蒙特利尔', 'モントリオール', 'America/Toronto'),
  City('Moscow', '莫斯科', 'モスクワ', 'Europe/Moscow'),
  City('Mumbai', '孟买', 'ムンバイ', 'Asia/Kolkata'),
  City('Munich', '慕尼黑', 'ミュンヘン', 'Europe/Berlin'),
  City('Nagoya', '名古屋', '名古屋', 'Asia/Tokyo'),
  City('Naha', '那霸', '那覇', 'Asia/Tokyo'),
  City('Nairobi', '内罗毕', 'ナイロビ', 'Africa/Nairobi'),
  City('Nanjing', '南京', '南京', 'Asia/Shanghai'),
  City('New York', '纽约', 'ニューヨーク', 'America/New_York'),
  City('Nice', '尼斯', 'ニース', 'Europe/Paris'),
  City('Osaka', '大阪', '大阪', 'Asia/Tokyo'),
  City('Oslo', '奥斯陆', 'オスロ', 'Europe/Oslo'),
  City('Paris', '巴黎', 'パリ', 'Europe/Paris'),
  City('Perth', '珀斯', 'パース', 'Australia/Perth'),
  City('Phnom Penh', '金边', 'プノンペン', 'Asia/Phnom_Penh'),
  City('Phoenix', '凤凰城', 'フェニックス', 'America/Phoenix'),
  City('Porto', '波尔图', 'ポルト', 'Europe/Lisbon'),
  City('Prague', '布拉格', 'プラハ', 'Europe/Prague'),
  City('Reykjavík', '雷克雅未克', 'レイキャビク', 'Atlantic/Reykjavik'),
  City('Riga', '里加', 'リガ', 'Europe/Riga'),
  City('Rio de Janeiro', '里约热内卢', 'リオデジャネイロ', 'America/Sao_Paulo'),
  City('Riyadh', '利雅得', 'リヤド', 'Asia/Riyadh'),
  City('Rome', '罗马', 'ローマ', 'Europe/Rome'),
  City('San Francisco', '旧金山', 'サンフランシスコ', 'America/Los_Angeles'),
  City('Santiago', '圣地亚哥', 'サンティアゴ', 'America/Santiago'),
  City('São Paulo', '圣保罗', 'サンパウロ', 'America/Sao_Paulo'),
  City('Sapporo', '札幌', '札幌', 'Asia/Tokyo'),
  City('Seattle', '西雅图', 'シアトル', 'America/Los_Angeles'),
  City('Sendai', '仙台', '仙台', 'Asia/Tokyo'),
  City('Seoul', '首尔', 'ソウル', 'Asia/Seoul'),
  City('Seville', '塞维利亚', 'セビリア', 'Europe/Madrid'),
  City('Shanghai', '上海', '上海', 'Asia/Shanghai'),
  City('Shenzhen', '深圳', '深圳', 'Asia/Shanghai'),
  City('Singapore', '新加坡', 'シンガポール', 'Asia/Singapore'),
  City('Sofia', '索非亚', 'ソフィア', 'Europe/Sofia'),
  City('Stockholm', '斯德哥尔摩', 'ストックホルム', 'Europe/Stockholm'),
  City('Sydney', '悉尼', 'シドニー', 'Australia/Sydney'),
  City('Taipei', '台北', '台北', 'Asia/Taipei'),
  City('Tallinn', '塔林', 'タリン', 'Europe/Tallinn'),
  City('Tashkent', '塔什干', 'タシケント', 'Asia/Tashkent'),
  City('Tbilisi', '第比利斯', 'トビリシ', 'Asia/Tbilisi'),
  City('Tehran', '德黑兰', 'テヘラン', 'Asia/Tehran'),
  City('Tel Aviv', '特拉维夫', 'テルアビブ', 'Asia/Jerusalem'),
  City('Tokyo', '东京', '東京', 'Asia/Tokyo'),
  City('Toronto', '多伦多', 'トロント', 'America/Toronto'),
  City('Ulaanbaatar', '乌兰巴托', 'ウランバートル', 'Asia/Ulaanbaatar'),
  City('Vancouver', '温哥华', 'バンクーバー', 'America/Vancouver'),
  City('Venice', '威尼斯', 'ヴェネツィア', 'Europe/Rome'),
  City('Vienna', '维也纳', 'ウィーン', 'Europe/Vienna'),
  City('Vientiane', '万象', 'ビエンチャン', 'Asia/Vientiane'),
  City('Vilnius', '维尔纽斯', 'ヴィリニュス', 'Europe/Vilnius'),
  City('Warsaw', '华沙', 'ワルシャワ', 'Europe/Warsaw'),
  City('Washington', '华盛顿', 'ワシントン', 'America/New_York'),
  City('Wellington', '惠灵顿', 'ウェリントン', 'Pacific/Auckland'),
  City('Wuhan', '武汉', '武漢', 'Asia/Shanghai'),
  City('Xi’an', '西安', '西安', 'Asia/Shanghai'),
  City('Yangon', '仰光', 'ヤンゴン', 'Asia/Yangon'),
  City('Yerevan', '埃里温', 'エレバン', 'Asia/Yerevan'),
  City('Zagreb', '萨格勒布', 'ザグレブ', 'Europe/Zagreb'),
  City('Zurich', '苏黎世', 'チューリッヒ', 'Europe/Zurich'),
];
