"""Copies the text the Android widgets, dialogs and notifications use from lib/l10n into Android's own resources.

    python tools/make_android_strings.py

The .arb files stay the one place where text is written; run this after changing them. A message missing from a
language is left out of its file, and Android then falls back to English. Messages keep their ICU form, and Words.kt
fills them in.
"""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
LANGUAGES = {'en': 'values', 'zh': 'values-b+zh+Hans', 'ja': 'values-ja'}
DESCRIPTIONS = {
    'widgetDescription': 'widget_description',
    'daymarkWidgetDescription': 'daymark_widget_description',
    'daymarkListWidgetDescription': 'daymark_list_widget_description',
    'meigenWidgetDescription': 'meigen_widget_description',
}
KEYS = '''
commonAdd commonCancel commonClose commonSave commonToday daymarkDay1 daymarkDaysAgo daymarkDaysLeft
daymarkIncludingToday daymarkNoRecordYet daymarkOrdinal daymarkTodayOne daymarkWeeksDaysSince daymarkWeeksDaysUntil
daymarkWeeksSince daymarkWeeksUntil daymarkWidgetList daymarkYearsDaysSince daymarkYearsDaysUntil daymarkYearsSince
daymarkYearsUntil reminderChannel mediaInProgress mediaWishList reminderBody reminderChannelBody
reminderTitle tasksMarkDone tasksMyDay widgetAListOrAFolderInside widgetAddATask widgetAddTo widgetAllDone
widgetCannotReadTheFileOpenCalico widgetChooseADaymark widgetChooseAnotherDaymark widgetChooseDaymarks
widgetChooseFolder widgetChooseOtherDaymarks widgetCouldNotAddTheTaskOpen widgetCouldNotRemove
widgetDataFolderUnavailable widgetDayAgo widgetDayLeft widgetDaysAgo widgetDaysLeft widgetFolderIsNotEmpty
widgetFolderPickerAlreadyOpen widgetInternalStorage widgetMochaListFileNotFound widgetNewTask widgetNoDaymarksYet
widgetNoQuotesYetTheFirstLine widgetNoTasksYet widgetNothingInProgressOrOnThe widgetNothingInYetTapToAdd
widgetOpenCalico widgetOpenDaymark widgetOpenMochaListInCalicoOnceTo widgetOpenPlainTasksInCalicoOnce
widgetOutOf5Stars widgetPicturePickerAlreadyOpen widgetSelectedPosition widgetSetup widgetShowOnTheWidget
widgetTasksFileNotFound widgetTasksFirstOpen widgetThatPictureCouldNotBeRead widgetThatPictureIsTooLarge
widgetTheTasksFileCouldNotBe widgetThisFileHasNoListsYet widgetWhatNeedsDoing widgetYourListIsEmpty
'''.split()


def escape(text):
    text = text.replace('\\', '\\\\').replace("'", "\\'").replace('"', '\\"')
    text = text.replace('&', '&amp;').replace('<', '&lt;')
    return '\\' + text if text[0] in '@?' else text


english = json.loads((ROOT / 'lib/l10n/app_en.arb').read_text('utf-8'))
missing = [key for key in [*KEYS, *DESCRIPTIONS] if key not in english]
if missing:
    raise SystemExit(f'Not in app_en.arb: {missing}')
for language, folder in LANGUAGES.items():
    words = json.loads((ROOT / f'lib/l10n/app_{language}.arb').read_text('utf-8'))
    rows = [('language', language)]
    rows += [(name, words[key]) for key, name in DESCRIPTIONS.items() if key in words]
    rows += [(key, words[key]) for key in KEYS if key in words]
    lines = ['<?xml version="1.0" encoding="utf-8"?>',
             '<!-- Written by tools/make_android_strings.py from lib/l10n. Change the text there. -->', '<resources>']
    lines += [f'    <string name="{name}" formatted="false">{escape(text)}</string>' for name, text in rows]
    path = ROOT / 'android/app/src/main/res' / folder / 'strings.xml'
    path.parent.mkdir(exist_ok=True)
    path.write_text('\n'.join([*lines, '</resources>', '']), 'utf-8')
    print(path.relative_to(ROOT), len(rows))
