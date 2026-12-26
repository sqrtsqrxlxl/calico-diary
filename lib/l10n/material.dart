import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

import 'l10n.dart';

/// The app counts weeks from Monday everywhere, so its calendars do too.
class _English extends MaterialLocalizationEnGb {
  _English(_Formats f)
    : super(
        fullYearFormat: f.year,
        compactDateFormat: f.compact,
        shortDateFormat: f.short,
        mediumDateFormat: f.medium,
        longDateFormat: f.long,
        yearMonthFormat: f.yearMonth,
        shortMonthDayFormat: f.monthDay,
        decimalFormat: f.decimal,
        twoDigitZeroPaddedFormat: f.twoDigits,
      );
  @override
  int get firstDayOfWeekIndex => 1;
}

class _Chinese extends MaterialLocalizationZhHans {
  _Chinese(_Formats f)
    : super(
        fullYearFormat: f.year,
        compactDateFormat: f.compact,
        shortDateFormat: f.short,
        mediumDateFormat: f.medium,
        longDateFormat: f.long,
        yearMonthFormat: f.yearMonth,
        shortMonthDayFormat: f.monthDay,
        decimalFormat: f.decimal,
        twoDigitZeroPaddedFormat: f.twoDigits,
      );
  @override
  int get firstDayOfWeekIndex => 1;
}

class _Japanese extends MaterialLocalizationJa {
  _Japanese(_Formats f)
    : super(
        fullYearFormat: f.year,
        compactDateFormat: f.compact,
        shortDateFormat: f.short,
        mediumDateFormat: f.medium,
        longDateFormat: f.long,
        yearMonthFormat: f.yearMonth,
        shortMonthDayFormat: f.monthDay,
        decimalFormat: f.decimal,
        twoDigitZeroPaddedFormat: f.twoDigits,
      );
  @override
  int get firstDayOfWeekIndex => 1;
}

class _Formats {
  _Formats(this.locale);
  final String locale;
  late final year = DateFormat.y(locale);
  late final compact = DateFormat.yMd(locale);
  late final short = DateFormat.yMMMd(locale);
  late final medium = DateFormat.MMMEd(locale);
  late final long = DateFormat.yMMMMEEEEd(locale);
  late final yearMonth = DateFormat.yMMMM(locale);
  late final monthDay = DateFormat.MMMd(locale);
  late final decimal = NumberFormat.decimalPattern(locale);
  late final twoDigits = NumberFormat('00', locale);
}

class _MondayFirstDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _MondayFirstDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final language = Language.of([locale]);
    // Loads the names of months and days that the formats need.
    GlobalMaterialLocalizations.delegate.load(language.locale);
    return SynchronousFuture<MaterialLocalizations>(switch (language) {
      Language.english => _English(_Formats('en_GB')),
      Language.chinese => _Chinese(_Formats('zh')),
      Language.japanese => _Japanese(_Formats('ja')),
    });
  }

  @override
  bool shouldReload(_MondayFirstDelegate old) => false;
}

const List<LocalizationsDelegate<dynamic>> toolboxLocalizations = [
  _MondayFirstDelegate(),
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

final toolboxLocales = [
  for (final language in Language.values) language.locale,
];
