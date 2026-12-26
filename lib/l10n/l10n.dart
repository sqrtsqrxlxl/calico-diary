import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../portable.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// A language the interface can be in.
enum Language {
  english('en', Locale('en', 'GB')),
  chinese('zh', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')),
  japanese('ja', Locale('ja'));

  const Language(this.id, this.locale);
  final String id;
  final Locale locale;

  /// Its name in itself, the same whatever the interface is in.
  String get label => switch (this) {
    english => tr.languageEnglish,
    chinese => tr.languageChinese,
    japanese => tr.languageJapanese,
  };

  /// The first of the device's languages that calico has. Traditional Chinese
  /// is not answered with Simplified.
  static Language of(Iterable<Locale> wanted) {
    for (final locale in wanted) {
      switch (locale.languageCode) {
        case 'en':
          return english;
        case 'ja':
          return japanese;
        case 'zh' when !isTraditional(locale):
          return chinese;
      }
    }
    return english;
  }
}

bool isTraditional(Locale locale) =>
    locale.languageCode == 'zh' &&
    (locale.scriptCode == 'Hant' ||
        (locale.scriptCode == null &&
            const {'TW', 'HK', 'MO'}.contains(locale.countryCode)));

/// The interface's text. A plain getter rather than something looked up in the
/// widget tree, because the files' own errors are worded here as well.
AppLocalizations get tr => _text;
AppLocalizations _text = lookupAppLocalizations(Language.english.locale);

/// What the interface is in now.
Language get language => languageNotifier.value;
final languageNotifier = ValueNotifier<Language>(Language.english);

/// The language chosen in calico, or null to follow the device.
Language? get chosenLanguage => _chosen;
Language? _chosen;

/// Switches to [choice], or to the device's language when it is null, and
/// repaints every screen, including the ones underneath the current one.
void setLanguage(Language? choice) {
  _chosen = choice;
  final next =
      choice ?? Language.of(WidgetsBinding.instance.platformDispatcher.locales);
  if (next == language) return;
  _text = lookupAppLocalizations(next.locale);
  languageNotifier.value = next;
  void rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(rebuild);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
}

/// Where the choice is remembered on this device.
Future<File> _file() async =>
    File('${(await appSupportDirectory()).path}/language.json');

/// Puts back the language chosen last time; the device's if none was.
Future<void> restoreLanguage() async {
  Language? saved;
  try {
    final file = await _file();
    if (await file.exists()) {
      final config = jsonDecode(await file.readAsString());
      if (config is Map) {
        saved = Language.values
            .where((l) => l.id == config['language'])
            .firstOrNull;
      }
    }
  } catch (_) {
    // An unreadable file only costs the choice, never the app.
  }
  setLanguage(saved);
  await configureNativeLanguage(saved?.id);
}

/// Switches to [choice] and remembers it, here and for the home-screen widgets.
Future<void> chooseLanguage(Language? choice) async {
  setLanguage(choice);
  try {
    await saveDeviceSettings(await _file(), {'language': choice?.id});
  } catch (_) {
    // The language still applies for this session.
  }
  await configureNativeLanguage(choice?.id);
}

/// The bundled fonts for Chinese and Japanese, the best match first. The three
/// draw many shared characters differently, so the order follows the interface
/// language, and in English the device's languages. [text] with kana in it is
/// Japanese whatever the interface is in.
List<String> cjkFonts([String text = '']) {
  const simplified = 'Calico Rounded SC';
  const traditional = 'Calico Rounded TC';
  const japanese = 'Calico Rounded JP';
  final first = switch (language) {
    _ when _kana.hasMatch(text) => japanese,
    Language.japanese => japanese,
    Language.chinese => simplified,
    Language.english => () {
      for (final locale in WidgetsBinding.instance.platformDispatcher.locales) {
        if (locale.languageCode == 'ja') return japanese;
        if (isTraditional(locale)) return traditional;
        if (locale.languageCode == 'zh') return simplified;
      }
      return simplified;
    }(),
  };
  return [
    first,
    for (final font in const [simplified, traditional, japanese])
      if (font != first) font,
  ];
}

final _kana = RegExp('[\u3041-\u3096\u30a1-\u30fa]');
