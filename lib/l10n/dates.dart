import 'l10n.dart';

/// Dates as each language writes them. Only what is shown goes through here;
/// files keep their own format.

bool get _english => language == Language.english;

/// "Mon", "周一", "月". Monday is 1.
String shortWeekday(int weekday) => [
  tr.calendarMonShort,
  tr.calendarTueShort,
  tr.calendarWedShort,
  tr.calendarThuShort,
  tr.calendarFriShort,
  tr.calendarSatShort,
  tr.calendarSunShort,
][weekday - 1];

/// "Monday", "星期一", "月曜日".
String longWeekday(int weekday) => [
  tr.calendarMonFull,
  tr.calendarTueFull,
  tr.calendarWedFull,
  tr.calendarThuFull,
  tr.calendarFriFull,
  tr.calendarSatFull,
  tr.calendarSunFull,
][weekday - 1];

/// One character for a small round button: "M", "一", "月".
String weekdayLetter(int weekday) => switch (language) {
  Language.english => longWeekday(weekday)[0],
  Language.chinese => shortWeekday(weekday).substring(1),
  Language.japanese => shortWeekday(weekday),
};

String monthName(int month) => [
  tr.calendarMonth1,
  tr.calendarMonth2,
  tr.calendarMonth3,
  tr.calendarMonth4,
  tr.calendarMonth5,
  tr.calendarMonth6,
  tr.calendarMonth7,
  tr.calendarMonth8,
  tr.calendarMonth9,
  tr.calendarMonth10,
  tr.calendarMonth11,
  tr.calendarMonth12,
][month - 1];

/// "4 January", "1月4日".
String dayAndMonth(DateTime day) => _english
    ? '${day.day} ${monthName(day.month)}'
    : '${monthName(day.month)}${day.day}日';

/// "4 January 2027", "2027年1月4日".
String plainDate(DateTime day) => _english
    ? '${dayAndMonth(day)} ${day.year}'
    : '${day.year}年${dayAndMonth(day)}';

/// "January 2027", "2027年1月".
String monthAndYear(DateTime day) => _english
    ? '${monthName(day.month)} ${day.year}'
    : '${day.year}年${monthName(day.month)}';

/// "Monday, 4 January 2027", "2027年1月4日（周一）".
String longDate(DateTime day) => _english
    ? '${longWeekday(day.weekday)}, ${plainDate(day)}'
    : '${plainDate(day)}（${shortWeekday(day.weekday)}）';

/// "Monday, 4 January", "1月4日（周一）".
String weekdayAndDay(DateTime day) => _english
    ? '${longWeekday(day.weekday)}, ${dayAndMonth(day)}'
    : '${dayAndMonth(day)}（${shortWeekday(day.weekday)}）';

/// "Mon 4 Jan 2027", "2027年1月4日（周一）".
String mediumDate(DateTime day) => _english
    ? '${shortWeekday(day.weekday)} ${_shortDay(day)} ${day.year}'
    : longDate(day);

String _shortDay(DateTime day) =>
    '${day.day} ${monthName(day.month).substring(0, 3)}';

/// "8 Dec", "12月8日", with the year when it is not [now]'s year.
String shortDate(DateTime date, {DateTime? now}) {
  if (date.year != (now ?? DateTime.now()).year) {
    return _english ? '${_shortDay(date)} ${date.year}' : plainDate(date);
  }
  return _english ? _shortDay(date) : dayAndMonth(date);
}

/// [shortDate] with its weekday: "Tue 8 Dec", "12月8日（周二）".
String shortDateWithWeekday(DateTime date, {DateTime? now}) => _english
    ? '${shortWeekday(date.weekday)} ${shortDate(date, now: now)}'
    : '${shortDate(date, now: now)}（${shortWeekday(date.weekday)}）';

/// "Sat 26 to Sun 27 Dec 2026", "12月26日至27日".
String dateSpan(DateTime from, DateTime to) {
  final sameMonth = from.month == to.month && from.year == to.year;
  return tr.travelDates(
    from: !_english
        ? dayAndMonth(from)
        : sameMonth
        ? '${shortWeekday(from.weekday)} ${from.day}'
        : '${shortWeekday(from.weekday)} ${_shortDay(from)}',
    to: _english
        ? mediumDate(to)
        : sameMonth
        ? '${to.day}日'
        : dayAndMonth(to),
  );
}

/// "4 – 10 January", "28 January – 3 February", "1月4日 – 10日".
String dayRange(DateTime from, DateTime to) {
  if (from.month != to.month) {
    return '${dayAndMonth(from)} – ${dayAndMonth(to)}';
  }
  return _english
      ? '${from.day} – ${dayAndMonth(to)}'
      : '${dayAndMonth(from)} – ${to.day}日';
}
