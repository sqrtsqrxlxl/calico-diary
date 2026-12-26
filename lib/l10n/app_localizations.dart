import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('zh'),
  ];

  /// No description provided for @widgetNoDaymarksYet.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get widgetNoDaymarksYet;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @widgetOpenDaymark.
  ///
  /// In en, this message translates to:
  /// **'Open Daymark'**
  String get widgetOpenDaymark;

  /// No description provided for @widgetChooseDaymarks.
  ///
  /// In en, this message translates to:
  /// **'Choose entries'**
  String get widgetChooseDaymarks;

  /// No description provided for @widgetChooseADaymark.
  ///
  /// In en, this message translates to:
  /// **'Choose an entry'**
  String get widgetChooseADaymark;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @widgetSelectedPosition.
  ///
  /// In en, this message translates to:
  /// **'Selected, position {n}'**
  String widgetSelectedPosition({required int n});

  /// No description provided for @widgetCannotReadTheFileOpenCalico.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the file. Open calico to check it.'**
  String get widgetCannotReadTheFileOpenCalico;

  /// No description provided for @widgetChooseAnotherDaymark.
  ///
  /// In en, this message translates to:
  /// **'Choose another entry'**
  String get widgetChooseAnotherDaymark;

  /// No description provided for @widgetChooseOtherDaymarks.
  ///
  /// In en, this message translates to:
  /// **'Change selection'**
  String get widgetChooseOtherDaymarks;

  /// No description provided for @widgetFolderPickerAlreadyOpen.
  ///
  /// In en, this message translates to:
  /// **'Folder picker already open'**
  String get widgetFolderPickerAlreadyOpen;

  /// No description provided for @widgetPicturePickerAlreadyOpen.
  ///
  /// In en, this message translates to:
  /// **'Picture picker already open'**
  String get widgetPicturePickerAlreadyOpen;

  /// No description provided for @widgetInternalStorage.
  ///
  /// In en, this message translates to:
  /// **'Internal storage/'**
  String get widgetInternalStorage;

  /// No description provided for @widgetFolderIsNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Folder is not empty'**
  String get widgetFolderIsNotEmpty;

  /// No description provided for @widgetCouldNotRemove.
  ///
  /// In en, this message translates to:
  /// **'Could not remove “{name}”.'**
  String widgetCouldNotRemove({required String name});

  /// No description provided for @widgetDataFolderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Data folder unavailable'**
  String get widgetDataFolderUnavailable;

  /// No description provided for @widgetThatPictureCouldNotBeRead.
  ///
  /// In en, this message translates to:
  /// **'That picture could not be read.'**
  String get widgetThatPictureCouldNotBeRead;

  /// No description provided for @widgetThatPictureIsTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Image too large.'**
  String get widgetThatPictureIsTooLarge;

  /// No description provided for @widgetNoQuotesYetTheFirstLine.
  ///
  /// In en, this message translates to:
  /// **'No quotes yet'**
  String get widgetNoQuotesYetTheFirstLine;

  /// No description provided for @tasksMyDay.
  ///
  /// In en, this message translates to:
  /// **'My Day'**
  String get tasksMyDay;

  /// No description provided for @widgetOpenMochaListInCalicoOnceTo.
  ///
  /// In en, this message translates to:
  /// **'Open MochaList once in calico.'**
  String get widgetOpenMochaListInCalicoOnceTo;

  /// No description provided for @widgetMochaListFileNotFound.
  ///
  /// In en, this message translates to:
  /// **'MochaList file not found.'**
  String get widgetMochaListFileNotFound;

  /// No description provided for @widgetOpenPlainTasksInCalicoOnce.
  ///
  /// In en, this message translates to:
  /// **'Open Plain Tasks once in calico.'**
  String get widgetOpenPlainTasksInCalicoOnce;

  /// No description provided for @widgetTasksFileNotFound.
  ///
  /// In en, this message translates to:
  /// **'Tasks file not found.'**
  String get widgetTasksFileNotFound;

  /// No description provided for @widgetOutOf5Stars.
  ///
  /// In en, this message translates to:
  /// **'{rating} out of 5 stars'**
  String widgetOutOf5Stars({required String rating});

  /// No description provided for @widgetMyList.
  ///
  /// In en, this message translates to:
  /// **'My list'**
  String get widgetMyList;

  /// No description provided for @widgetUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get widgetUntitled;

  /// No description provided for @widgetNothingInYetTapToAdd.
  ///
  /// In en, this message translates to:
  /// **'No tasks in “{name}”. Tap + to add one.'**
  String widgetNothingInYetTapToAdd({required String name});

  /// No description provided for @widgetNoTasksYet.
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get widgetNoTasksYet;

  /// No description provided for @widgetAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done ✓'**
  String get widgetAllDone;

  /// No description provided for @widgetYourListIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty list'**
  String get widgetYourListIsEmpty;

  /// No description provided for @mediaInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get mediaInProgress;

  /// No description provided for @mediaWishList.
  ///
  /// In en, this message translates to:
  /// **'Wish list'**
  String get mediaWishList;

  /// No description provided for @widgetNothingInProgressOrOnThe.
  ///
  /// In en, this message translates to:
  /// **'No titles in progress or on your wish list'**
  String get widgetNothingInProgressOrOnThe;

  /// No description provided for @widgetAddATask.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get widgetAddATask;

  /// No description provided for @widgetTasksFirstOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Plain Tasks in calico once first.'**
  String get widgetTasksFirstOpen;

  /// No description provided for @widgetTheTasksFileCouldNotBe.
  ///
  /// In en, this message translates to:
  /// **'The tasks file could not be read. Open calico to check it.'**
  String get widgetTheTasksFileCouldNotBe;

  /// No description provided for @widgetNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get widgetNewTask;

  /// No description provided for @widgetAddTo.
  ///
  /// In en, this message translates to:
  /// **'Add to “{folder}”'**
  String widgetAddTo({required String folder});

  /// No description provided for @widgetWhatNeedsDoing.
  ///
  /// In en, this message translates to:
  /// **'Task name'**
  String get widgetWhatNeedsDoing;

  /// No description provided for @widgetCouldNotAddTheTaskOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not add the task. Open calico to check the file.'**
  String get widgetCouldNotAddTheTaskOpen;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @widgetShowOnTheWidget.
  ///
  /// In en, this message translates to:
  /// **'Show on the widget'**
  String get widgetShowOnTheWidget;

  /// No description provided for @widgetAListOrAFolderInside.
  ///
  /// In en, this message translates to:
  /// **'A list, or a folder inside one'**
  String get widgetAListOrAFolderInside;

  /// No description provided for @widgetThisFileHasNoListsYet.
  ///
  /// In en, this message translates to:
  /// **'No lists in this file.'**
  String get widgetThisFileHasNoListsYet;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @kronoDataFileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Data file unavailable'**
  String get kronoDataFileUnavailable;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonDataFolder.
  ///
  /// In en, this message translates to:
  /// **'Data folder'**
  String get commonDataFolder;

  /// No description provided for @kronoKronoblokSettings.
  ///
  /// In en, this message translates to:
  /// **'Kronoblok settings'**
  String get kronoKronoblokSettings;

  /// No description provided for @kronoDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get kronoDay;

  /// No description provided for @kronoWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get kronoWeek;

  /// No description provided for @commonTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get commonTags;

  /// No description provided for @commonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @kronoPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get kronoPreviousDay;

  /// No description provided for @kronoPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get kronoPreviousWeek;

  /// No description provided for @kronoNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get kronoNextDay;

  /// No description provided for @kronoNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get kronoNextWeek;

  /// No description provided for @kronoTrackedThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Tracked this week'**
  String get kronoTrackedThisWeek;

  /// No description provided for @kronoWhereTheTimeWent.
  ///
  /// In en, this message translates to:
  /// **'Time breakdown'**
  String get kronoWhereTheTimeWent;

  /// No description provided for @kronoUnknownTag.
  ///
  /// In en, this message translates to:
  /// **'Unknown tag'**
  String get kronoUnknownTag;

  /// No description provided for @kronoYourPalette.
  ///
  /// In en, this message translates to:
  /// **'Palette'**
  String get kronoYourPalette;

  /// No description provided for @commonNewTag.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get commonNewTag;

  /// No description provided for @kronoStarterSets.
  ///
  /// In en, this message translates to:
  /// **'Starter sets'**
  String get kronoStarterSets;

  /// No description provided for @kronoAddAReadyMadeGroupOf.
  ///
  /// In en, this message translates to:
  /// **'Add preset tags to the palette.'**
  String get kronoAddAReadyMadeGroupOf;

  /// No description provided for @kronoAddedTheTags.
  ///
  /// In en, this message translates to:
  /// **'Added the “{name}” tags'**
  String kronoAddedTheTags({required String name});

  /// No description provided for @kronoArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived ({n})'**
  String kronoArchived({required int n});

  /// No description provided for @commonRestoreTag.
  ///
  /// In en, this message translates to:
  /// **'Restore tag'**
  String get commonRestoreTag;

  /// No description provided for @commonEnterAName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get commonEnterAName;

  /// No description provided for @kronoEnterASixDigitHexColour.
  ///
  /// In en, this message translates to:
  /// **'Enter a six-digit hex colour'**
  String get kronoEnterASixDigitHexColour;

  /// No description provided for @commonEditTag.
  ///
  /// In en, this message translates to:
  /// **'Edit tag'**
  String get commonEditTag;

  /// No description provided for @commonName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get commonName;

  /// No description provided for @kronoHexColour.
  ///
  /// In en, this message translates to:
  /// **'Hex colour'**
  String get kronoHexColour;

  /// No description provided for @kronoPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get kronoPresets;

  /// No description provided for @colourValue.
  ///
  /// In en, this message translates to:
  /// **'Colour {hex}'**
  String colourValue({required String hex});

  /// No description provided for @commonArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get commonArchive;

  /// No description provided for @commonDataFile.
  ///
  /// In en, this message translates to:
  /// **'Data file'**
  String get commonDataFile;

  /// No description provided for @commonReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get commonReload;

  /// No description provided for @daymarkDaysSince.
  ///
  /// In en, this message translates to:
  /// **'{n} days since {date}'**
  String daymarkDaysSince({required String date, required int n});

  /// No description provided for @daymarkNoRecordYet.
  ///
  /// In en, this message translates to:
  /// **'No record yet'**
  String get daymarkNoRecordYet;

  /// No description provided for @daymarkRecordNow.
  ///
  /// In en, this message translates to:
  /// **'Record now'**
  String get daymarkRecordNow;

  /// No description provided for @daymarkYourDaymarkFileIsMissing.
  ///
  /// In en, this message translates to:
  /// **'Your Daymark file is missing.'**
  String get daymarkYourDaymarkFileIsMissing;

  /// No description provided for @daymarkThatTimeIsStillToCome.
  ///
  /// In en, this message translates to:
  /// **'Choose a time no later than now.'**
  String get daymarkThatTimeIsStillToCome;

  /// No description provided for @commonEnterATitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a title.'**
  String get commonEnterATitle;

  /// No description provided for @daymarkAddDaymark.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get daymarkAddDaymark;

  /// No description provided for @daymarkEditDaymark.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get daymarkEditDaymark;

  /// No description provided for @daymarkCountDays.
  ///
  /// In en, this message translates to:
  /// **'Count days'**
  String get daymarkCountDays;

  /// No description provided for @daymarkToOrFromADate.
  ///
  /// In en, this message translates to:
  /// **'Specific date'**
  String get daymarkToOrFromADate;

  /// No description provided for @daymarkSinceILastDidIt.
  ///
  /// In en, this message translates to:
  /// **'Since last time'**
  String get daymarkSinceILastDidIt;

  /// No description provided for @commonTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get commonTitle;

  /// No description provided for @daymarkRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get daymarkRepeat;

  /// No description provided for @daymarkWhenTheDayIsOver.
  ///
  /// In en, this message translates to:
  /// **'When the day is over'**
  String get daymarkWhenTheDayIsOver;

  /// No description provided for @daymarkCountTheFirstDay.
  ///
  /// In en, this message translates to:
  /// **'Include the first day'**
  String get daymarkCountTheFirstDay;

  /// No description provided for @daymarkEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get daymarkEmoji;

  /// No description provided for @daymarkPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get daymarkPicture;

  /// No description provided for @daymarkRemovePicture.
  ///
  /// In en, this message translates to:
  /// **'Remove picture'**
  String get daymarkRemovePicture;

  /// No description provided for @commonColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get commonColour;

  /// No description provided for @daymarkNoColour.
  ///
  /// In en, this message translates to:
  /// **'No colour'**
  String get daymarkNoColour;

  /// No description provided for @commonMixAColour.
  ///
  /// In en, this message translates to:
  /// **'Mix a colour'**
  String get commonMixAColour;

  /// No description provided for @daymarkNeverRepeat.
  ///
  /// In en, this message translates to:
  /// **'Never repeat'**
  String get daymarkNeverRepeat;

  /// No description provided for @daymarkMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get daymarkMonthly;

  /// No description provided for @daymarkYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get daymarkYearly;

  /// No description provided for @daymarkKeepCounting.
  ///
  /// In en, this message translates to:
  /// **'Count days since'**
  String get daymarkKeepCounting;

  /// No description provided for @daymarkDay1.
  ///
  /// In en, this message translates to:
  /// **'Day 1'**
  String get daymarkDay1;

  /// No description provided for @daymarkIncludingToday.
  ///
  /// In en, this message translates to:
  /// **'{n} days including today'**
  String daymarkIncludingToday({required int n});

  /// No description provided for @daymarkDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day until} other{{n} days until}}'**
  String daymarkDaysLeft({required int n});

  /// No description provided for @daymarkOrdinal.
  ///
  /// In en, this message translates to:
  /// **'Day {n}'**
  String daymarkOrdinal({required int n});

  /// No description provided for @daymarkDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day since} other{{n} days since}}'**
  String daymarkDaysAgo({required int n});

  /// No description provided for @daymarkInvalidEntry.
  ///
  /// In en, this message translates to:
  /// **'Invalid entry'**
  String get daymarkInvalidEntry;

  /// No description provided for @daymarkUpdateCalicoToOpenThisDaymark.
  ///
  /// In en, this message translates to:
  /// **'Update calico to open this Daymark file. The original is unchanged.'**
  String get daymarkUpdateCalicoToOpenThisDaymark;

  /// No description provided for @daymarkDuplicateIdentifiers.
  ///
  /// In en, this message translates to:
  /// **'Duplicate identifiers'**
  String get daymarkDuplicateIdentifiers;

  /// No description provided for @daymarkUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported'**
  String get daymarkUnsupported;

  /// No description provided for @daymarkCannotReadTheDaymarkFileIt.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the Daymark file. It has been preserved.'**
  String get daymarkCannotReadTheDaymarkFileIt;

  /// No description provided for @daymarkHowManyDaysUntilThenHow.
  ///
  /// In en, this message translates to:
  /// **'Add a date or log the last time you did something.'**
  String get daymarkHowManyDaysUntilThenHow;

  /// No description provided for @daymarkComingUp.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get daymarkComingUp;

  /// No description provided for @daymarkLookingBack.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get daymarkLookingBack;

  /// No description provided for @daymarkRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded “{title}”'**
  String daymarkRecorded({required String title});

  /// No description provided for @daymarkNothingArchived.
  ///
  /// In en, this message translates to:
  /// **'No archived entries'**
  String get daymarkNothingArchived;

  /// No description provided for @commonRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get commonRestore;

  /// No description provided for @daymarkDeleteDaymark.
  ///
  /// In en, this message translates to:
  /// **'Delete entry?'**
  String get daymarkDeleteDaymark;

  /// No description provided for @daymarkWillBeDeleted.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will be deleted.'**
  String daymarkWillBeDeleted({required String title});

  /// No description provided for @daymarkDeleteHistory.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}” and {n, plural, =1{its only record} other{all {n} records}}?'**
  String daymarkDeleteHistory({required int n, required String title});

  /// No description provided for @daymarkDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{title}”'**
  String daymarkDeleted({required String title});

  /// No description provided for @daymarkThisDaymarkWasDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get daymarkThisDaymarkWasDeleted;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @daymarkTodayIsDay.
  ///
  /// In en, this message translates to:
  /// **'Today is day {n}'**
  String daymarkTodayIsDay({required int n});

  /// No description provided for @daymarkDaysToday.
  ///
  /// In en, this message translates to:
  /// **'{n} days elapsed'**
  String daymarkDaysToday({required int n});

  /// No description provided for @daymarkNextMilestone.
  ///
  /// In en, this message translates to:
  /// **'Next milestone'**
  String get daymarkNextMilestone;

  /// No description provided for @daymarkDay.
  ///
  /// In en, this message translates to:
  /// **'Day {n}'**
  String daymarkDay({required int n});

  /// No description provided for @daymarkDayCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String daymarkDayCount({required int n});

  /// No description provided for @daymarkRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get daymarkRepeats;

  /// No description provided for @daymarkFrom.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String daymarkFrom({required String date});

  /// No description provided for @daymarkAverageInterval.
  ///
  /// In en, this message translates to:
  /// **'Average interval'**
  String get daymarkAverageInterval;

  /// No description provided for @daymarkLongestInterval.
  ///
  /// In en, this message translates to:
  /// **'Longest interval'**
  String get daymarkLongestInterval;

  /// No description provided for @commonHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get commonHistory;

  /// No description provided for @daymarkDeletedARecord.
  ///
  /// In en, this message translates to:
  /// **'Deleted a record'**
  String get daymarkDeletedARecord;

  /// No description provided for @daymarkEditRecord.
  ///
  /// In en, this message translates to:
  /// **'Edit record'**
  String get daymarkEditRecord;

  /// No description provided for @mediaYourMochaListDatabaseIsMissing.
  ///
  /// In en, this message translates to:
  /// **'Your MochaList database is missing.'**
  String get mediaYourMochaListDatabaseIsMissing;

  /// No description provided for @mediaOpenAMochaListDatabaseFirst.
  ///
  /// In en, this message translates to:
  /// **'Open a MochaList database first.'**
  String get mediaOpenAMochaListDatabaseFirst;

  /// No description provided for @mediaFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get mediaFinished;

  /// No description provided for @mediaOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get mediaOnHold;

  /// No description provided for @mediaDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get mediaDropped;

  /// No description provided for @mediaInvalidTag.
  ///
  /// In en, this message translates to:
  /// **'Invalid tag'**
  String get mediaInvalidTag;

  /// No description provided for @mediaBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get mediaBook;

  /// No description provided for @mediaPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get mediaPlay;

  /// No description provided for @mediaStageShow.
  ///
  /// In en, this message translates to:
  /// **'Stage show'**
  String get mediaStageShow;

  /// No description provided for @mediaMusical.
  ///
  /// In en, this message translates to:
  /// **'Musical'**
  String get mediaMusical;

  /// No description provided for @mediaFilm.
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get mediaFilm;

  /// No description provided for @mediaAnime.
  ///
  /// In en, this message translates to:
  /// **'Anime'**
  String get mediaAnime;

  /// No description provided for @mediaTVDrama.
  ///
  /// In en, this message translates to:
  /// **'TV drama'**
  String get mediaTVDrama;

  /// No description provided for @mediaOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get mediaOther;

  /// No description provided for @mediaUpdateCalicoToOpenThisMochaList.
  ///
  /// In en, this message translates to:
  /// **'Update calico to open this MochaList file. The original is unchanged.'**
  String get mediaUpdateCalicoToOpenThisMochaList;

  /// No description provided for @mediaInvalidOrDuplicateIdentifiers.
  ///
  /// In en, this message translates to:
  /// **'Invalid or duplicate identifiers'**
  String get mediaInvalidOrDuplicateIdentifiers;

  /// No description provided for @mediaCannotReadMochaListDataTheFile.
  ///
  /// In en, this message translates to:
  /// **'Cannot read MochaList data. The file has been preserved.'**
  String get mediaCannotReadMochaListDataTheFile;

  /// No description provided for @mediaDeleteEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete entry?'**
  String get mediaDeleteEntry;

  /// No description provided for @mediaWillBeRemovedFromYourList.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will be removed from your list.'**
  String mediaWillBeRemovedFromYourList({required String title});

  /// No description provided for @mediaMovedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to {status}'**
  String mediaMovedTo({required String status});

  /// No description provided for @commonMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get commonMore;

  /// No description provided for @mediaAddEntry.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get mediaAddEntry;

  /// No description provided for @mediaFindAnEntry.
  ///
  /// In en, this message translates to:
  /// **'Find an entry…'**
  String get mediaFindAnEntry;

  /// No description provided for @mediaGroupEntries.
  ///
  /// In en, this message translates to:
  /// **'Group entries'**
  String get mediaGroupEntries;

  /// No description provided for @mediaGroupByStatus.
  ///
  /// In en, this message translates to:
  /// **'Group by status'**
  String get mediaGroupByStatus;

  /// No description provided for @mediaGroupByTag.
  ///
  /// In en, this message translates to:
  /// **'Group by tag'**
  String get mediaGroupByTag;

  /// No description provided for @mediaEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get mediaEverything;

  /// No description provided for @mediaNothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get mediaNothingMatches;

  /// No description provided for @mediaSearchHelp.
  ///
  /// In en, this message translates to:
  /// **'Try another search or clear the tag filter.'**
  String get mediaSearchHelp;

  /// No description provided for @mediaYourListIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No titles yet'**
  String get mediaYourListIsEmpty;

  /// No description provided for @mediaAddSomethingYouDLikeTo.
  ///
  /// In en, this message translates to:
  /// **'Add a title to track its status and rating.'**
  String get mediaAddSomethingYouDLikeTo;

  /// No description provided for @mediaUntagged.
  ///
  /// In en, this message translates to:
  /// **'Untagged'**
  String get mediaUntagged;

  /// No description provided for @mediaEntryActions.
  ///
  /// In en, this message translates to:
  /// **'Entry actions'**
  String get mediaEntryActions;

  /// No description provided for @mediaMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get mediaMoveTo;

  /// No description provided for @mediaRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get mediaRating;

  /// No description provided for @mediaUnrated.
  ///
  /// In en, this message translates to:
  /// **'Unrated'**
  String get mediaUnrated;

  /// No description provided for @mediaOutOf5.
  ///
  /// In en, this message translates to:
  /// **'{rating} out of 5'**
  String mediaOutOf5({required String rating});

  /// No description provided for @mediaEnterATitleAndChooseA.
  ///
  /// In en, this message translates to:
  /// **'Enter a title and choose a tag.'**
  String get mediaEnterATitleAndChooseA;

  /// No description provided for @mediaEditEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get mediaEditEntry;

  /// No description provided for @commonTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get commonTag;

  /// No description provided for @commonStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get commonStatus;

  /// No description provided for @mediaRatingTapOrSlide.
  ///
  /// In en, this message translates to:
  /// **'Rating · tap or slide'**
  String get mediaRatingTapOrSlide;

  /// No description provided for @mediaRating5.
  ///
  /// In en, this message translates to:
  /// **'Rating · {rating} / 5'**
  String mediaRating5({required String rating});

  /// No description provided for @mediaClearRating.
  ///
  /// In en, this message translates to:
  /// **'Clear rating'**
  String get mediaClearRating;

  /// No description provided for @commonNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get commonNotes;

  /// No description provided for @commonAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get commonAddTag;

  /// No description provided for @mediaTapATagToRenameIt.
  ///
  /// In en, this message translates to:
  /// **'Tap a tag to rename it. Archived tags stay on existing entries only.'**
  String get mediaTapATagToRenameIt;

  /// No description provided for @commonArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get commonArchived;

  /// No description provided for @commonArchiveTag.
  ///
  /// In en, this message translates to:
  /// **'Archive tag'**
  String get commonArchiveTag;

  /// No description provided for @commonATagWithThisNameAlready.
  ///
  /// In en, this message translates to:
  /// **'A tag with this name already exists'**
  String get commonATagWithThisNameAlready;

  /// No description provided for @meigenYourMeigenFileIsMissing.
  ///
  /// In en, this message translates to:
  /// **'Your Meigen file is missing.'**
  String get meigenYourMeigenFileIsMissing;

  /// No description provided for @meigenALineWasSavedLessThan.
  ///
  /// In en, this message translates to:
  /// **'Less than an hour since the last entry. Your draft is still here.'**
  String get meigenALineWasSavedLessThan;

  /// No description provided for @meigenCopySkipped.
  ///
  /// In en, this message translates to:
  /// **'A sync-conflict copy couldn\'t be read, so its lines aren\'t shown. It is still in your folder: {name}'**
  String meigenCopySkipped({required String name});

  /// No description provided for @meigenThisLineWasDeleted.
  ///
  /// In en, this message translates to:
  /// **'This line was deleted.'**
  String get meigenThisLineWasDeleted;

  /// No description provided for @meigenWriteSomethingFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter some text.'**
  String get meigenWriteSomethingFirst;

  /// No description provided for @meigenKeepItToOneLine.
  ///
  /// In en, this message translates to:
  /// **'Enter one line only.'**
  String get meigenKeepItToOneLine;

  /// No description provided for @meigenYourLineWasnTSaved.
  ///
  /// In en, this message translates to:
  /// **'{error} Your line wasn\'t saved.'**
  String meigenYourLineWasnTSaved({required String error});

  /// No description provided for @meigenPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish quote'**
  String get meigenPublish;

  /// No description provided for @meigenReopenMeigenToWriteYourNext.
  ///
  /// In en, this message translates to:
  /// **'Reopen Meigen to write another line.'**
  String get meigenReopenMeigenToWriteYourNext;

  /// No description provided for @meigenNextDated.
  ///
  /// In en, this message translates to:
  /// **'Next entry available {date} at {time}'**
  String meigenNextDated({required String date, required String time});

  /// No description provided for @meigenKeepItToOneLineThe.
  ///
  /// In en, this message translates to:
  /// **'You can only paste one line.'**
  String get meigenKeepItToOneLineThe;

  /// No description provided for @meigenOneLine.
  ///
  /// In en, this message translates to:
  /// **'Write a line'**
  String get meigenOneLine;

  /// No description provided for @meigenDeleteLine.
  ///
  /// In en, this message translates to:
  /// **'Delete line?'**
  String get meigenDeleteLine;

  /// No description provided for @commonThisCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get commonThisCannotBeUndone;

  /// No description provided for @tasksCouldNotReloadTheFile.
  ///
  /// In en, this message translates to:
  /// **'Could not reload the file. {error}'**
  String tasksCouldNotReloadTheFile({required String error});

  /// No description provided for @tasksLineWasKeptAsTextIt.
  ///
  /// In en, this message translates to:
  /// **'Line {n} was kept as text. It wasn\'t recognised as a task or heading.'**
  String tasksLineWasKeptAsTextIt({required int n});

  /// No description provided for @tasksLineHasAnUnrecognisedDueDate.
  ///
  /// In en, this message translates to:
  /// **'Line {n} has an unrecognised due date.'**
  String tasksLineHasAnUnrecognisedDueDate({required int n});

  /// No description provided for @tasksParentNotFound.
  ///
  /// In en, this message translates to:
  /// **'Parent not found'**
  String get tasksParentNotFound;

  /// No description provided for @tasksParentReferenceIsAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'Parent reference is ambiguous'**
  String get tasksParentReferenceIsAmbiguous;

  /// No description provided for @tasksNoParentInThisSection.
  ///
  /// In en, this message translates to:
  /// **'No parent in this section'**
  String get tasksNoParentInThisSection;

  /// No description provided for @tasksCircularDependency.
  ///
  /// In en, this message translates to:
  /// **'Circular dependency'**
  String get tasksCircularDependency;

  /// No description provided for @tasksLine.
  ///
  /// In en, this message translates to:
  /// **'Line {n} — {warning}'**
  String tasksLine({required int n, required String warning});

  /// No description provided for @tasksEnterANameOnOneLine.
  ///
  /// In en, this message translates to:
  /// **'Enter a name on one line.'**
  String get tasksEnterANameOnOneLine;

  /// No description provided for @tasksThereAreThreeHeadingLevels.
  ///
  /// In en, this message translates to:
  /// **'There are three heading levels.'**
  String get tasksThereAreThreeHeadingLevels;

  /// No description provided for @taskCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 task} other{{n} tasks}}'**
  String taskCount({required int n});

  /// No description provided for @tasksNothingLeftToTickOff.
  ///
  /// In en, this message translates to:
  /// **'No tasks to mark as done'**
  String get tasksNothingLeftToTickOff;

  /// No description provided for @taskCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Ticked off 1 task} other{Ticked off {n} tasks}}'**
  String taskCompletedCount({required int n});

  /// No description provided for @taskDeletedCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Deleted 1 task} other{Deleted {n} tasks}}'**
  String taskDeletedCount({required int n});

  /// No description provided for @taskMoveCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Move 1 task to…} other{Move {n} tasks to…}}'**
  String taskMoveCount({required int n});

  /// No description provided for @tasksNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get tasksNewFolder;

  /// No description provided for @tasksMakeOneAndMoveTheTasks.
  ///
  /// In en, this message translates to:
  /// **'Make one and move the tasks into it'**
  String get tasksMakeOneAndMoveTheTasks;

  /// No description provided for @taskMovedCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Moved 1 task} other{Moved {n} tasks}} to “{name}”'**
  String taskMovedCount({required int n, required String name});

  /// No description provided for @tasksEnterANameThatNoOther.
  ///
  /// In en, this message translates to:
  /// **'A list with this name already exists.'**
  String get tasksEnterANameThatNoOther;

  /// No description provided for @taskInvalidFolderName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name on one line, without \"=\".'**
  String get taskInvalidFolderName;

  /// No description provided for @tasksPutItInside.
  ///
  /// In en, this message translates to:
  /// **'Put it inside'**
  String get tasksPutItInside;

  /// No description provided for @tasksNothingMakeItANewList.
  ///
  /// In en, this message translates to:
  /// **'Nothing: make it a new list'**
  String get tasksNothingMakeItANewList;

  /// No description provided for @tasksNewListNamed.
  ///
  /// In en, this message translates to:
  /// **'New list — {name}'**
  String tasksNewListNamed({required String name});

  /// No description provided for @tasksLocation.
  ///
  /// In en, this message translates to:
  /// **'Location — {path}'**
  String tasksLocation({required String path});

  /// No description provided for @tasksCreateAndMove.
  ///
  /// In en, this message translates to:
  /// **'Create and move'**
  String get tasksCreateAndMove;

  /// No description provided for @tasksCouldNotReopenTheFile.
  ///
  /// In en, this message translates to:
  /// **'Could not reopen the file. {error}'**
  String tasksCouldNotReopenTheFile({required String error});

  /// No description provided for @tasksEditFile.
  ///
  /// In en, this message translates to:
  /// **'Edit file'**
  String get tasksEditFile;

  /// No description provided for @tasksSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get tasksSaveChanges;

  /// No description provided for @tasksAddList.
  ///
  /// In en, this message translates to:
  /// **'Add list'**
  String get tasksAddList;

  /// No description provided for @tasksAddFolder.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get tasksAddFolder;

  /// No description provided for @tasksAddSubfolder.
  ///
  /// In en, this message translates to:
  /// **'Add subfolder'**
  String get tasksAddSubfolder;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @tasksRenameList.
  ///
  /// In en, this message translates to:
  /// **'Rename list'**
  String get tasksRenameList;

  /// No description provided for @tasksRenameFolder.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get tasksRenameFolder;

  /// No description provided for @commonRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get commonRename;

  /// No description provided for @tasksDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String tasksDelete({required String name});

  /// No description provided for @tasksThisIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'This {kind} is empty.'**
  String tasksThisIsEmpty({required String kind});

  /// No description provided for @tasksThisAlsoDeletesTheFoldersAnd.
  ///
  /// In en, this message translates to:
  /// **'This also deletes the folders and {n, plural, =1{1 task} other{{n} tasks}} inside.'**
  String tasksThisAlsoDeletesTheFoldersAnd({required int n});

  /// No description provided for @tasksDeleteOrKeep.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 task inside. Keep it} other{{n} tasks inside. Keep them}} in “{parent}” or delete as well?'**
  String tasksDeleteOrKeep({required int n, required String parent});

  /// No description provided for @tasksKeepTasks.
  ///
  /// In en, this message translates to:
  /// **'Keep tasks'**
  String get tasksKeepTasks;

  /// No description provided for @tasksDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get tasksDeleteAll;

  /// No description provided for @tasksAll.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get tasksAll;

  /// No description provided for @tasksUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tasksUpcoming;

  /// No description provided for @tasksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tasksCompleted;

  /// No description provided for @tasksYourLists.
  ///
  /// In en, this message translates to:
  /// **'Your lists'**
  String get tasksYourLists;

  /// No description provided for @tasksAllLists.
  ///
  /// In en, this message translates to:
  /// **'All lists'**
  String get tasksAllLists;

  /// No description provided for @tasksOpenATextFile.
  ///
  /// In en, this message translates to:
  /// **'Open a text file'**
  String get tasksOpenATextFile;

  /// No description provided for @tasksCreateATextFile.
  ///
  /// In en, this message translates to:
  /// **'Create a text file'**
  String get tasksCreateATextFile;

  /// No description provided for @tasksUndoLastChange.
  ///
  /// In en, this message translates to:
  /// **'Undo last change'**
  String get tasksUndoLastChange;

  /// No description provided for @tasksStopSelecting.
  ///
  /// In en, this message translates to:
  /// **'Stop selecting'**
  String get tasksStopSelecting;

  /// No description provided for @commonSelected.
  ///
  /// In en, this message translates to:
  /// **'{n} selected'**
  String commonSelected({required int n});

  /// No description provided for @tasksMoveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get tasksMoveToFolder;

  /// No description provided for @tasksMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get tasksMarkDone;

  /// No description provided for @tasksDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get tasksDeleteSelected;

  /// No description provided for @tasksLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get tasksLists;

  /// No description provided for @tasksReloadFile.
  ///
  /// In en, this message translates to:
  /// **'Reload file'**
  String get tasksReloadFile;

  /// No description provided for @tasksToDo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get tasksToDo;

  /// No description provided for @tasksWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get tasksWaiting;

  /// No description provided for @tasksDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tasksDone;

  /// No description provided for @tasksFindATask.
  ///
  /// In en, this message translates to:
  /// **'Find a task…'**
  String get tasksFindATask;

  /// No description provided for @fileNoteCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 file note} other{{n} file notes}}'**
  String fileNoteCount({required int n});

  /// No description provided for @tasksFileNotes.
  ///
  /// In en, this message translates to:
  /// **'File notes'**
  String get tasksFileNotes;

  /// No description provided for @tasksUnsavedPreview.
  ///
  /// In en, this message translates to:
  /// **'Unsaved preview'**
  String get tasksUnsavedPreview;

  /// No description provided for @tasksNoTasksInThisView.
  ///
  /// In en, this message translates to:
  /// **'No tasks in this view'**
  String get tasksNoTasksInThisView;

  /// No description provided for @tasksNoMatchingTasks.
  ///
  /// In en, this message translates to:
  /// **'No matching tasks.'**
  String get tasksNoMatchingTasks;

  /// No description provided for @tasksSearchLooksAtTaskTitlesAnd.
  ///
  /// In en, this message translates to:
  /// **'Search looks at task titles and section names.'**
  String get tasksSearchLooksAtTaskTitlesAnd;

  /// No description provided for @tasksAfter.
  ///
  /// In en, this message translates to:
  /// **'After “{title}”'**
  String tasksAfter({required String title});

  /// No description provided for @tasksReminderDated.
  ///
  /// In en, this message translates to:
  /// **'Reminder · {date}'**
  String tasksReminderDated({required String date});

  /// No description provided for @tasksNotDone.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get tasksNotDone;

  /// No description provided for @commonUnselect.
  ///
  /// In en, this message translates to:
  /// **'Unselect'**
  String get commonUnselect;

  /// No description provided for @commonSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get commonSelect;

  /// No description provided for @tasksMarkNotDone.
  ///
  /// In en, this message translates to:
  /// **'Mark not done'**
  String get tasksMarkNotDone;

  /// No description provided for @tasksAddIn.
  ///
  /// In en, this message translates to:
  /// **'Add {kind} in “{name}”'**
  String tasksAddIn({required String kind, required String name});

  /// No description provided for @tasksOptionsFor.
  ///
  /// In en, this message translates to:
  /// **'Options for “{name}”'**
  String tasksOptionsFor({required String name});

  /// No description provided for @tasksDeleteList.
  ///
  /// In en, this message translates to:
  /// **'Delete list'**
  String get tasksDeleteList;

  /// No description provided for @tasksDeleteFolder.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get tasksDeleteFolder;

  /// No description provided for @tasksTheFileChangedOutsideTheApp.
  ///
  /// In en, this message translates to:
  /// **'The file changed outside the app. Reload it before making this change.'**
  String get tasksTheFileChangedOutsideTheApp;

  /// No description provided for @commonTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get commonTomorrow;

  /// No description provided for @commonYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get commonYesterday;

  /// No description provided for @tasksTime.
  ///
  /// In en, this message translates to:
  /// **'{label} time'**
  String tasksTime({required String label});

  /// No description provided for @tasksTheTimeIsSavedWithThe.
  ///
  /// In en, this message translates to:
  /// **'Saves the reminder time without sending a notification.'**
  String get tasksTheTimeIsSavedWithThe;

  /// No description provided for @commonNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get commonNone;

  /// No description provided for @tasksClear.
  ///
  /// In en, this message translates to:
  /// **'Clear {label}'**
  String tasksClear({required String label});

  /// No description provided for @commonChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get commonChooseFolder;

  /// No description provided for @tasksNewList.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get tasksNewList;

  /// No description provided for @tasksNewSubfolder.
  ///
  /// In en, this message translates to:
  /// **'New subfolder'**
  String get tasksNewSubfolder;

  /// No description provided for @tasksEnterATitleWithoutSemicolonsOr.
  ///
  /// In en, this message translates to:
  /// **'Enter a title without semicolons or line breaks.'**
  String get tasksEnterATitleWithoutSemicolonsOr;

  /// No description provided for @tasksCouldNotSavePleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Please try again.'**
  String get tasksCouldNotSavePleaseTryAgain;

  /// No description provided for @tasksAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get tasksAddTask;

  /// No description provided for @tasksEditTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get tasksEditTask;

  /// No description provided for @tasksDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get tasksDescription;

  /// No description provided for @tasksNotesLinksDetails.
  ///
  /// In en, this message translates to:
  /// **'Notes, links, details…'**
  String get tasksNotesLinksDetails;

  /// No description provided for @tasksWhereThisTaskGoes.
  ///
  /// In en, this message translates to:
  /// **'Where this task goes'**
  String get tasksWhereThisTaskGoes;

  /// No description provided for @tasksMoveThisTaskToAnotherFolder.
  ///
  /// In en, this message translates to:
  /// **'Move this task to another folder'**
  String get tasksMoveThisTaskToAnotherFolder;

  /// No description provided for @tasksDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get tasksDue;

  /// No description provided for @tasksReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get tasksReminder;

  /// No description provided for @tasksStars.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get tasksStars;

  /// No description provided for @tasksStarCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 star} other{{n} stars}}'**
  String tasksStarCount({required int n});

  /// No description provided for @tallyYourTallyFileIsMissing.
  ///
  /// In en, this message translates to:
  /// **'Your Tally file is missing.'**
  String get tallyYourTallyFileIsMissing;

  /// No description provided for @tallyEnterANumberSuchAs2.
  ///
  /// In en, this message translates to:
  /// **'Enter a number, such as 2 or 0.5.'**
  String get tallyEnterANumberSuchAs2;

  /// No description provided for @tallyInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Invalid amount'**
  String get tallyInvalidAmount;

  /// No description provided for @tallyInvalidCounter.
  ///
  /// In en, this message translates to:
  /// **'Invalid counter'**
  String get tallyInvalidCounter;

  /// No description provided for @tallyUpdateCalicoToOpenThisTally.
  ///
  /// In en, this message translates to:
  /// **'Update calico to open this Tally file. The original is unchanged.'**
  String get tallyUpdateCalicoToOpenThisTally;

  /// No description provided for @tallyCannotReadTheTallyFileIt.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the Tally file. It has been preserved.'**
  String get tallyCannotReadTheTallyFileIt;

  /// No description provided for @tallyAddCounter.
  ///
  /// In en, this message translates to:
  /// **'Add counter'**
  String get tallyAddCounter;

  /// No description provided for @tallyNoCountersYet.
  ///
  /// In en, this message translates to:
  /// **'No counters yet'**
  String get tallyNoCountersYet;

  /// No description provided for @tallyToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} today'**
  String tallyToday({required String amount});

  /// No description provided for @tallySubtract.
  ///
  /// In en, this message translates to:
  /// **'Subtract {amount}'**
  String tallySubtract({required String amount});

  /// No description provided for @tallyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {amount}'**
  String tallyAdd({required String amount});

  /// No description provided for @tallyEnterAnAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get tallyEnterAnAmount;

  /// No description provided for @tallyDeleteCounter.
  ///
  /// In en, this message translates to:
  /// **'Delete counter?'**
  String get tallyDeleteCounter;

  /// No description provided for @tallyAndItsEntireHistoryWillBe.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its entire history will be deleted.'**
  String tallyAndItsEntireHistoryWillBe({required String name});

  /// No description provided for @tallyThisCounterWasDeleted.
  ///
  /// In en, this message translates to:
  /// **'This counter was deleted'**
  String get tallyThisCounterWasDeleted;

  /// No description provided for @tallyAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get tallyAllTime;

  /// No description provided for @tallyTakeAway.
  ///
  /// In en, this message translates to:
  /// **'Take away'**
  String get tallyTakeAway;

  /// No description provided for @tallyThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get tallyThisWeek;

  /// No description provided for @tallyThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get tallyThisMonth;

  /// No description provided for @tallyDeletedAChange.
  ///
  /// In en, this message translates to:
  /// **'History entry deleted'**
  String get tallyDeletedAChange;

  /// No description provided for @tallyEnterAName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get tallyEnterAName;

  /// No description provided for @tallyTheStepMustBeMoreThan.
  ///
  /// In en, this message translates to:
  /// **'The step must be more than zero.'**
  String get tallyTheStepMustBeMoreThan;

  /// No description provided for @tallyEditCounter.
  ///
  /// In en, this message translates to:
  /// **'Edit counter'**
  String get tallyEditCounter;

  /// No description provided for @tallyStepSize.
  ///
  /// In en, this message translates to:
  /// **'Step size'**
  String get tallyStepSize;

  /// No description provided for @tallyUnitOptional.
  ///
  /// In en, this message translates to:
  /// **'Unit (optional)'**
  String get tallyUnitOptional;

  /// No description provided for @tallyEditChange.
  ///
  /// In en, this message translates to:
  /// **'Edit change'**
  String get tallyEditChange;

  /// No description provided for @tallyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get tallyAmount;

  /// No description provided for @tallyEnterAnAmountOrDeleteThe.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount or delete this entry.'**
  String get tallyEnterAnAmountOrDeleteThe;

  /// No description provided for @sharedInvalidDate.
  ///
  /// In en, this message translates to:
  /// **'Invalid date'**
  String get sharedInvalidDate;

  /// No description provided for @sharedInvalidTimestamp.
  ///
  /// In en, this message translates to:
  /// **'Invalid timestamp'**
  String get sharedInvalidTimestamp;

  /// No description provided for @sharedH.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String sharedH({required String hours});

  /// No description provided for @sharedMin.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String sharedMin({required String minutes});

  /// No description provided for @sharedS.
  ///
  /// In en, this message translates to:
  /// **'S {s}%'**
  String sharedS({required String s});

  /// No description provided for @sharedL.
  ///
  /// In en, this message translates to:
  /// **'L {l}%'**
  String sharedL({required String l});

  /// No description provided for @sharedSaturationAndLightness.
  ///
  /// In en, this message translates to:
  /// **'Saturation and lightness'**
  String get sharedSaturationAndLightness;

  /// No description provided for @colourDescription.
  ///
  /// In en, this message translates to:
  /// **'{s} percent saturation, {l} percent lightness'**
  String colourDescription({required String l, required String s});

  /// No description provided for @sharedHue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get sharedHue;

  /// No description provided for @sharedDegrees.
  ///
  /// In en, this message translates to:
  /// **'{h} degrees'**
  String sharedDegrees({required String h});

  /// No description provided for @kronoTapBlocksToSelect.
  ///
  /// In en, this message translates to:
  /// **'Tap blocks to select'**
  String get kronoTapBlocksToSelect;

  /// No description provided for @kronoBlockSelection.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 block selected} other{{n} blocks selected}} · choose a tag'**
  String kronoBlockSelection({required int n});

  /// No description provided for @kronoAlsoSelectEveryBlockBetweenThe.
  ///
  /// In en, this message translates to:
  /// **'Include all blocks in between'**
  String get kronoAlsoSelectEveryBlockBetweenThe;

  /// No description provided for @kronoRange.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get kronoRange;

  /// No description provided for @kronoSelectTheWholeDay.
  ///
  /// In en, this message translates to:
  /// **'Select the whole day'**
  String get kronoSelectTheWholeDay;

  /// No description provided for @kronoAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get kronoAll;

  /// No description provided for @kronoCancelSelection.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get kronoCancelSelection;

  /// No description provided for @kronoEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get kronoEraser;

  /// No description provided for @travelTransit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get travelTransit;

  /// No description provided for @travelTapWhenYouLeave.
  ///
  /// In en, this message translates to:
  /// **'Tap when you leave'**
  String get travelTapWhenYouLeave;

  /// No description provided for @travelSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get travelSetUp;

  /// No description provided for @travelFlight.
  ///
  /// In en, this message translates to:
  /// **'Flight'**
  String get travelFlight;

  /// No description provided for @travelTrain.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get travelTrain;

  /// No description provided for @travelBus.
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get travelBus;

  /// No description provided for @travelBoat.
  ///
  /// In en, this message translates to:
  /// **'Boat'**
  String get travelBoat;

  /// No description provided for @travelCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get travelCar;

  /// No description provided for @travelOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get travelOther;

  /// No description provided for @travelFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get travelFrom;

  /// No description provided for @travelTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get travelTo;

  /// No description provided for @travelWhereTo.
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get travelWhereTo;

  /// No description provided for @travelWhereFrom.
  ///
  /// In en, this message translates to:
  /// **'Where from?'**
  String get travelWhereFrom;

  /// No description provided for @travelCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get travelCity;

  /// No description provided for @travelSameTime.
  ///
  /// In en, this message translates to:
  /// **'Same time'**
  String get travelSameTime;

  /// No description provided for @travelDifference.
  ///
  /// In en, this message translates to:
  /// **'Time difference'**
  String get travelDifference;

  /// No description provided for @travelFlightTime.
  ///
  /// In en, this message translates to:
  /// **'Flight time'**
  String get travelFlightTime;

  /// No description provided for @travelTime.
  ///
  /// In en, this message translates to:
  /// **'Travel time'**
  String get travelTime;

  /// No description provided for @travelNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get travelNotSet;

  /// No description provided for @travelLeaves.
  ///
  /// In en, this message translates to:
  /// **'Leaves'**
  String get travelLeaves;

  /// No description provided for @travelTimeZone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get travelTimeZone;

  /// No description provided for @travelLands.
  ///
  /// In en, this message translates to:
  /// **'Lands'**
  String get travelLands;

  /// No description provided for @travelArrives.
  ///
  /// In en, this message translates to:
  /// **'Arrives'**
  String get travelArrives;

  /// No description provided for @travelLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get travelLess;

  /// No description provided for @travelMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get travelMore;

  /// No description provided for @travelEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get travelEarlier;

  /// No description provided for @travelLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get travelLater;

  /// No description provided for @travelRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get travelRemove;

  /// No description provided for @travelDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get travelDone;

  /// No description provided for @travelHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} {minutes} min'**
  String travelHoursMinutes({required String hours, required int minutes});

  /// No description provided for @travelRoute.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String travelRoute({required String from, required String to});

  /// No description provided for @travelInZone.
  ///
  /// In en, this message translates to:
  /// **'{place}, {zone}'**
  String travelInZone({required String place, required String zone});

  /// No description provided for @travelDates.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String travelDates({required String from, required String to});

  /// No description provided for @travelAfterLeaving.
  ///
  /// In en, this message translates to:
  /// **'{time} after leaving, {tag}'**
  String travelAfterLeaving({required String time, required String tag});

  /// No description provided for @travelUse.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}”'**
  String travelUse({required String name});

  /// No description provided for @travelClash.
  ///
  /// In en, this message translates to:
  /// **'This overlaps another journey.'**
  String get travelClash;

  /// No description provided for @kronoInvalidEventHeader.
  ///
  /// In en, this message translates to:
  /// **'Invalid event header'**
  String get kronoInvalidEventHeader;

  /// No description provided for @kronoInvalidSlot.
  ///
  /// In en, this message translates to:
  /// **'Invalid slot'**
  String get kronoInvalidSlot;

  /// No description provided for @kronoUnknownChange.
  ///
  /// In en, this message translates to:
  /// **'Unknown change'**
  String get kronoUnknownChange;

  /// No description provided for @kronoEmptyEvent.
  ///
  /// In en, this message translates to:
  /// **'Empty event'**
  String get kronoEmptyEvent;

  /// No description provided for @kronoCannotReadTheOriginalIsUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Cannot read {name}. The original is unchanged.'**
  String kronoCannotReadTheOriginalIsUnchanged({required String name});

  /// No description provided for @kronoEveryday.
  ///
  /// In en, this message translates to:
  /// **'Everyday'**
  String get kronoEveryday;

  /// No description provided for @kronoSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get kronoSleep;

  /// No description provided for @kronoWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get kronoWork;

  /// No description provided for @kronoFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get kronoFood;

  /// No description provided for @presetMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get presetMove;

  /// No description provided for @kronoLife.
  ///
  /// In en, this message translates to:
  /// **'Life'**
  String get kronoLife;

  /// No description provided for @kronoRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get kronoRest;

  /// No description provided for @kronoFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get kronoFocus;

  /// No description provided for @kronoDeepWork.
  ///
  /// In en, this message translates to:
  /// **'Deep work'**
  String get kronoDeepWork;

  /// No description provided for @kronoLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get kronoLearning;

  /// No description provided for @kronoCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get kronoCreating;

  /// No description provided for @kronoAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get kronoAdmin;

  /// No description provided for @kronoBreak.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get kronoBreak;

  /// No description provided for @fileThisFileChangedOutsideTheApp.
  ///
  /// In en, this message translates to:
  /// **'This file changed outside the app. Reload before saving.'**
  String get fileThisFileChangedOutsideTheApp;

  /// No description provided for @fileFileError.
  ///
  /// In en, this message translates to:
  /// **'File error.'**
  String get fileFileError;

  /// No description provided for @fileTheSystemRefusedTheRequest.
  ///
  /// In en, this message translates to:
  /// **'The system refused the request ({code}).'**
  String fileTheSystemRefusedTheRequest({required String code});

  /// No description provided for @fileTheFileIsNotInA.
  ///
  /// In en, this message translates to:
  /// **'The file is not in a format this app understands.'**
  String get fileTheFileIsNotInA;

  /// No description provided for @fileInvalidRelativeDataPath.
  ///
  /// In en, this message translates to:
  /// **'Invalid relative data path'**
  String get fileInvalidRelativeDataPath;

  /// No description provided for @fileDataFolderIsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Data folder is unavailable'**
  String get fileDataFolderIsUnavailable;

  /// No description provided for @fileRefusingToRemoveALink.
  ///
  /// In en, this message translates to:
  /// **'Refusing to remove a link'**
  String get fileRefusingToRemoveALink;

  /// No description provided for @fileThatPictureIsLargerThan20.
  ///
  /// In en, this message translates to:
  /// **'That picture is larger than 20 MB.'**
  String get fileThatPictureIsLargerThan20;

  /// No description provided for @fileChooseAJPEGPNGWebPGIF.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG, WebP, GIF or BMP picture.'**
  String get fileChooseAJPEGPNGWebPGIF;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Kronoblok reminder'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'Log your activities since {time}.'**
  String reminderBody({required String time});

  /// No description provided for @reminderMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 minute} other{{n} minutes}}'**
  String reminderMinutes({required int n});

  /// No description provided for @reminder1Hour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get reminder1Hour;

  /// No description provided for @reminderHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} hours'**
  String reminderHours({required String hours});

  /// No description provided for @reminderNextDate.
  ///
  /// In en, this message translates to:
  /// **'Next reminder around {time} on {date}'**
  String reminderNextDate({required String date, required String time});

  /// No description provided for @reminderReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderReminders;

  /// No description provided for @reminderANudgeToFillInWhat.
  ///
  /// In en, this message translates to:
  /// **'Remind me to log my time'**
  String get reminderANudgeToFillInWhat;

  /// No description provided for @reminderEvery.
  ///
  /// In en, this message translates to:
  /// **'Every {interval}'**
  String reminderEvery({required String interval});

  /// No description provided for @reminderH.
  ///
  /// In en, this message translates to:
  /// **'{n} h'**
  String reminderH({required int n});

  /// No description provided for @reminder30Minutes.
  ///
  /// In en, this message translates to:
  /// **'30 minutes'**
  String get reminder30Minutes;

  /// No description provided for @reminder24Hours.
  ///
  /// In en, this message translates to:
  /// **'24 hours'**
  String get reminder24Hours;

  /// No description provided for @reminderNotificationsAreOffForCalicoReminders.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for calico. Reminders won\'t appear.'**
  String get reminderNotificationsAreOffForCalicoReminders;

  /// No description provided for @reminderOpenNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get reminderOpenNotificationSettings;

  /// No description provided for @reminderOnThisComputerRemindersWorkWhile.
  ///
  /// In en, this message translates to:
  /// **'Reminders work while calico is open or minimised.'**
  String get reminderOnThisComputerRemindersWorkWhile;

  /// No description provided for @fileCannotReadTheKronoblokDatabaseThe.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the Kronoblok database. The file has been preserved.'**
  String get fileCannotReadTheKronoblokDatabaseThe;

  /// No description provided for @fileUnsupportedKronoblokFormatTheFilesHave.
  ///
  /// In en, this message translates to:
  /// **'Unsupported Kronoblok format. The files have been preserved.'**
  String get fileUnsupportedKronoblokFormatTheFilesHave;

  /// No description provided for @fileCannotReadKronoblokDataForThe.
  ///
  /// In en, this message translates to:
  /// **'Cannot read Kronoblok data for {month}. The original is unchanged.'**
  String fileCannotReadKronoblokDataForThe({required String month});

  /// No description provided for @fileTheMonthlyDataPathIsNot.
  ///
  /// In en, this message translates to:
  /// **'The monthly data path is not a folder.'**
  String get fileTheMonthlyDataPathIsNot;

  /// No description provided for @fileMonthlyHistoryExistsButItsSettings.
  ///
  /// In en, this message translates to:
  /// **'Monthly history exists but its settings file is missing. Restore the settings file first.'**
  String get fileMonthlyHistoryExistsButItsSettings;

  /// No description provided for @fileAMonthlyHistoryFileIsMissing.
  ///
  /// In en, this message translates to:
  /// **'A monthly history file is missing. Restore it before continuing.'**
  String get fileAMonthlyHistoryFileIsMissing;

  /// No description provided for @fileYourDataFileIsMissingChoose.
  ///
  /// In en, this message translates to:
  /// **'Your data file is missing. Choose its folder again.'**
  String get fileYourDataFileIsMissingChoose;

  /// No description provided for @fileYourDataFileIsMissing.
  ///
  /// In en, this message translates to:
  /// **'Your data file is missing.'**
  String get fileYourDataFileIsMissing;

  /// No description provided for @fileOpenADataFileFirst.
  ///
  /// In en, this message translates to:
  /// **'Open a data file first.'**
  String get fileOpenADataFileFirst;

  /// No description provided for @fileAnActivityEditMustStayWithin.
  ///
  /// In en, this message translates to:
  /// **'An activity edit must stay within one month.'**
  String get fileAnActivityEditMustStayWithin;

  /// No description provided for @homeTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get homeTheme;

  /// No description provided for @homeOnePaletteForAllSixTools.
  ///
  /// In en, this message translates to:
  /// **'Applies to all tools.'**
  String get homeOnePaletteForAllSixTools;

  /// No description provided for @homeWhichFileShouldOpen.
  ///
  /// In en, this message translates to:
  /// **'Which file should {app} open?'**
  String homeWhichFileShouldOpen({required String app});

  /// No description provided for @homeSeveralFilesWereFoundYourChoice.
  ///
  /// In en, this message translates to:
  /// **'Several files found. This choice will be saved for this folder.'**
  String get homeSeveralFilesWereFoundYourChoice;

  /// No description provided for @homeKronoblok.
  ///
  /// In en, this message translates to:
  /// **'Time log in 30-minute blocks'**
  String get homeKronoblok;

  /// No description provided for @homePlainTasks.
  ///
  /// In en, this message translates to:
  /// **'To-do lists'**
  String get homePlainTasks;

  /// No description provided for @homeMochaList.
  ///
  /// In en, this message translates to:
  /// **'Reading and viewing log'**
  String get homeMochaList;

  /// No description provided for @homeDaymark.
  ///
  /// In en, this message translates to:
  /// **'Countdowns'**
  String get homeDaymark;

  /// No description provided for @homeTally.
  ///
  /// In en, this message translates to:
  /// **'Counters'**
  String get homeTally;

  /// No description provided for @homeMeigen.
  ///
  /// In en, this message translates to:
  /// **'Publish a quote!'**
  String get homeMeigen;

  /// No description provided for @homeNotChosenYet.
  ///
  /// In en, this message translates to:
  /// **'Not chosen yet'**
  String get homeNotChosenYet;

  /// No description provided for @homeYourFilesStayInYourFolder.
  ///
  /// In en, this message translates to:
  /// **'Data is saved as plain text and JSON.'**
  String get homeYourFilesStayInYourFolder;

  /// No description provided for @homeHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeHome;

  /// No description provided for @homeMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get homeMenu;

  /// No description provided for @homeChooseWhereYourDataLives.
  ///
  /// In en, this message translates to:
  /// **'Choose a data folder'**
  String get homeChooseWhereYourDataLives;

  /// No description provided for @storageIntro.
  ///
  /// In en, this message translates to:
  /// **'Each tool saves its own files. You can use an existing synced folder.'**
  String get storageIntro;

  /// No description provided for @homeChooseDataFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose data folder'**
  String get homeChooseDataFolder;

  /// No description provided for @homeDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get homeDismiss;

  /// No description provided for @homeChangeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change folder'**
  String get homeChangeFolder;

  /// No description provided for @homeReloadFolder.
  ///
  /// In en, this message translates to:
  /// **'Reload folder'**
  String get homeReloadFolder;

  /// No description provided for @homeNoFolderChosen.
  ///
  /// In en, this message translates to:
  /// **'No folder chosen'**
  String get homeNoFolderChosen;

  /// No description provided for @homeChooseTheFolderWithYourData.
  ///
  /// In en, this message translates to:
  /// **'Choose an existing data folder or an empty folder.'**
  String get homeChooseTheFolderWithYourData;

  /// No description provided for @homeThisFolderIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get homeThisFolderIsEmpty;

  /// No description provided for @storageFirstUse.
  ///
  /// In en, this message translates to:
  /// **'Files are created when you first open each tool.'**
  String get storageFirstUse;

  /// No description provided for @themeLavenderHaze.
  ///
  /// In en, this message translates to:
  /// **'Lavender Haze'**
  String get themeLavenderHaze;

  /// No description provided for @themePaleLilacAndDeepVioletDreamy.
  ///
  /// In en, this message translates to:
  /// **'Lilac and violet'**
  String get themePaleLilacAndDeepVioletDreamy;

  /// No description provided for @themeDesertRose.
  ///
  /// In en, this message translates to:
  /// **'Desert Rose'**
  String get themeDesertRose;

  /// No description provided for @themeDustyRoseAndBurgundySoftAnd.
  ///
  /// In en, this message translates to:
  /// **'Dusty pink and burgundy'**
  String get themeDustyRoseAndBurgundySoftAnd;

  /// No description provided for @themeOceanDepths.
  ///
  /// In en, this message translates to:
  /// **'Ocean Depths'**
  String get themeOceanDepths;

  /// No description provided for @themeCalmNavyAndTealSeriousFocused.
  ///
  /// In en, this message translates to:
  /// **'Navy and teal'**
  String get themeCalmNavyAndTealSeriousFocused;

  /// No description provided for @themeSunsetBoulevard.
  ///
  /// In en, this message translates to:
  /// **'Sunset Boulevard'**
  String get themeSunsetBoulevard;

  /// No description provided for @themeWarmOrangeAndSandEnergetic.
  ///
  /// In en, this message translates to:
  /// **'Orange and sand'**
  String get themeWarmOrangeAndSandEnergetic;

  /// No description provided for @themeForestCanopy.
  ///
  /// In en, this message translates to:
  /// **'Forest Canopy'**
  String get themeForestCanopy;

  /// No description provided for @themeDeepGreensOnIvoryQuietEarthy.
  ///
  /// In en, this message translates to:
  /// **'Dark green and ivory'**
  String get themeDeepGreensOnIvoryQuietEarthy;

  /// No description provided for @themeModernMinimalist.
  ///
  /// In en, this message translates to:
  /// **'Modern Minimalist'**
  String get themeModernMinimalist;

  /// No description provided for @themeGreysOnlyVeryCleanLittlePersonality.
  ///
  /// In en, this message translates to:
  /// **'Greyscale'**
  String get themeGreysOnlyVeryCleanLittlePersonality;

  /// No description provided for @themeGoldenHour.
  ///
  /// In en, this message translates to:
  /// **'Golden Hour'**
  String get themeGoldenHour;

  /// No description provided for @themeMustardAndChocolateCosyAutumnal.
  ///
  /// In en, this message translates to:
  /// **'Mustard and dark brown'**
  String get themeMustardAndChocolateCosyAutumnal;

  /// No description provided for @themeArcticFrost.
  ///
  /// In en, this message translates to:
  /// **'Arctic Frost'**
  String get themeArcticFrost;

  /// No description provided for @themeIcyBlueAndSteelCrispClinical.
  ///
  /// In en, this message translates to:
  /// **'Ice blue and steel grey'**
  String get themeIcyBlueAndSteelCrispClinical;

  /// No description provided for @themeBotanicalGarden.
  ///
  /// In en, this message translates to:
  /// **'Botanical Garden'**
  String get themeBotanicalGarden;

  /// No description provided for @themeFernMarigoldTerracottaLively.
  ///
  /// In en, this message translates to:
  /// **'Fern green, marigold and terracotta'**
  String get themeFernMarigoldTerracottaLively;

  /// No description provided for @themeTechInnovation.
  ///
  /// In en, this message translates to:
  /// **'Tech Innovation'**
  String get themeTechInnovation;

  /// No description provided for @themeDarkWithElectricBlueBoldTechy.
  ///
  /// In en, this message translates to:
  /// **'Dark with bright blue'**
  String get themeDarkWithElectricBlueBoldTechy;

  /// No description provided for @themeMidnightGalaxy.
  ///
  /// In en, this message translates to:
  /// **'Midnight Galaxy'**
  String get themeMidnightGalaxy;

  /// No description provided for @themeDeepPurpleDarkModeDramatic.
  ///
  /// In en, this message translates to:
  /// **'Dark purple'**
  String get themeDeepPurpleDarkModeDramatic;

  /// No description provided for @themePebblePaper.
  ///
  /// In en, this message translates to:
  /// **'Pebble & Paper'**
  String get themePebblePaper;

  /// No description provided for @themeCreamInkAndAWarmClay.
  ///
  /// In en, this message translates to:
  /// **'Cream, ink and terracotta'**
  String get themeCreamInkAndAWarmClay;

  /// No description provided for @themeMidnightMocha.
  ///
  /// In en, this message translates to:
  /// **'Midnight Mocha'**
  String get themeMidnightMocha;

  /// No description provided for @themeDesertRoseAfterDarkForNight.
  ///
  /// In en, this message translates to:
  /// **'Dark version of Desert Rose'**
  String get themeDesertRoseAfterDarkForNight;

  /// No description provided for @themeSageNotebook.
  ///
  /// In en, this message translates to:
  /// **'Sage Notebook'**
  String get themeSageNotebook;

  /// No description provided for @themeSoftGreensLikeAPaperPlanner.
  ///
  /// In en, this message translates to:
  /// **'Sage green'**
  String get themeSoftGreensLikeAPaperPlanner;

  /// No description provided for @themePaperInk.
  ///
  /// In en, this message translates to:
  /// **'Paper & Ink'**
  String get themePaperInk;

  /// No description provided for @themeBlackAndWhiteWithOneRed.
  ///
  /// In en, this message translates to:
  /// **'Black, white and red'**
  String get themeBlackAndWhiteWithOneRed;

  /// No description provided for @themeCitrusGrove.
  ///
  /// In en, this message translates to:
  /// **'Citrus Grove'**
  String get themeCitrusGrove;

  /// No description provided for @themeSunnyCreamAndOrangeCheerful.
  ///
  /// In en, this message translates to:
  /// **'Cream and orange'**
  String get themeSunnyCreamAndOrangeCheerful;

  /// No description provided for @themeNordicFjord.
  ///
  /// In en, this message translates to:
  /// **'Nordic Fjord'**
  String get themeNordicFjord;

  /// No description provided for @themeMistyBlueGreyAndSlateCool.
  ///
  /// In en, this message translates to:
  /// **'Blue-grey and slate'**
  String get themeMistyBlueGreyAndSlateCool;

  /// No description provided for @sharedClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get sharedClearSearch;

  /// No description provided for @sharedRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sharedRetry;

  /// No description provided for @sharedBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get sharedBack;

  /// No description provided for @sharedLegacyFilesConflictAllOriginalsAre.
  ///
  /// In en, this message translates to:
  /// **'Legacy files conflict. All originals are unchanged.'**
  String get sharedLegacyFilesConflictAllOriginalsAre;

  /// No description provided for @sharedYourTasksFileIsMissing.
  ///
  /// In en, this message translates to:
  /// **'Your tasks file is missing.'**
  String get sharedYourTasksFileIsMissing;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Use system language'**
  String get languageSystem;

  /// No description provided for @languageNote.
  ///
  /// In en, this message translates to:
  /// **'Only the interface language changes.'**
  String get languageNote;

  /// No description provided for @listNoun.
  ///
  /// In en, this message translates to:
  /// **'list'**
  String get listNoun;

  /// No description provided for @folderNoun.
  ///
  /// In en, this message translates to:
  /// **'folder'**
  String get folderNoun;

  /// No description provided for @subfolderNoun.
  ///
  /// In en, this message translates to:
  /// **'subfolder'**
  String get subfolderNoun;

  /// No description provided for @taskOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get taskOverdue;

  /// No description provided for @taskOverdueDate.
  ///
  /// In en, this message translates to:
  /// **'Overdue · {date}'**
  String taskOverdueDate({required String date});

  /// No description provided for @taskDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due · {date}'**
  String taskDueDate({required String date});

  /// No description provided for @taskUnknownParent.
  ///
  /// In en, this message translates to:
  /// **'Unresolved prerequisite'**
  String get taskUnknownParent;

  /// No description provided for @taskAfterUnknown.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an unresolved prerequisite'**
  String get taskAfterUnknown;

  /// No description provided for @slotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Unrecorded'**
  String get slotEmpty;

  /// No description provided for @slotDescription.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}, {tag}'**
  String slotDescription({
    required String end,
    required String start,
    required String tag,
  });

  /// No description provided for @reminderChannel.
  ///
  /// In en, this message translates to:
  /// **'Kronoblok reminders'**
  String get reminderChannel;

  /// No description provided for @reminderChannelBody.
  ///
  /// In en, this message translates to:
  /// **'Reminders to log your time.'**
  String get reminderChannelBody;

  /// No description provided for @reminderToday.
  ///
  /// In en, this message translates to:
  /// **'Next reminder around {time} today'**
  String reminderToday({required String time});

  /// No description provided for @reminderTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Next reminder around {time} tomorrow'**
  String reminderTomorrow({required String time});

  /// No description provided for @nextLineToday.
  ///
  /// In en, this message translates to:
  /// **'Next entry available at {time}'**
  String nextLineToday({required String time});

  /// No description provided for @nextLineTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Next entry available tomorrow at {time}'**
  String nextLineTomorrow({required String time});

  /// No description provided for @daymarkWidgetList.
  ///
  /// In en, this message translates to:
  /// **'Daymark list'**
  String get daymarkWidgetList;

  /// No description provided for @daymarkDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get daymarkDate;

  /// No description provided for @daymarkLast.
  ///
  /// In en, this message translates to:
  /// **'Last time'**
  String get daymarkLast;

  /// No description provided for @tallyAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get tallyAddButton;

  /// No description provided for @moveAction.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveAction;

  /// No description provided for @tallyMeasure.
  ///
  /// In en, this message translates to:
  /// **'{amount} {unit}'**
  String tallyMeasure({required String amount, required String unit});

  /// No description provided for @daymarkTodayOne.
  ///
  /// In en, this message translates to:
  /// **'Today · Day 1'**
  String get daymarkTodayOne;

  /// No description provided for @daymarkTime.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String daymarkTime({required String date, required String time});

  /// No description provided for @durationMixed.
  ///
  /// In en, this message translates to:
  /// **'{days} d {hours} h'**
  String durationMixed({required String days, required String hours});

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes({required String hours, required String minutes});

  /// No description provided for @noRating.
  ///
  /// In en, this message translates to:
  /// **'No rating'**
  String get noRating;

  /// No description provided for @expand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get expand;

  /// No description provided for @collapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapse;

  /// No description provided for @fold.
  ///
  /// In en, this message translates to:
  /// **'Fold'**
  String get fold;

  /// No description provided for @untracked.
  ///
  /// In en, this message translates to:
  /// **'Untracked'**
  String get untracked;

  /// No description provided for @restoredTitle.
  ///
  /// In en, this message translates to:
  /// **'Restored “{title}”'**
  String restoredTitle({required String title});

  /// No description provided for @archivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived “{title}”'**
  String archivedTitle({required String title});

  /// No description provided for @archivePage.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archivePage;

  /// No description provided for @moveTreeExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand “{name}”'**
  String moveTreeExpand({required String name});

  /// No description provided for @moveTreeCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse “{name}”'**
  String moveTreeCollapse({required String name});

  /// No description provided for @folderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add folder in “{name}”'**
  String folderAdd({required String name});

  /// No description provided for @subfolderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add subfolder in “{name}”'**
  String subfolderAdd({required String name});

  /// No description provided for @taskListEmpty.
  ///
  /// In en, this message translates to:
  /// **'This list is empty.'**
  String get taskListEmpty;

  /// No description provided for @taskFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty.'**
  String get taskFolderEmpty;

  /// No description provided for @tasksHeading.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksHeading;

  /// No description provided for @widgetAddTaskButton.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get widgetAddTaskButton;

  /// No description provided for @reminderOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off reminders'**
  String get reminderOff;

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'{duration} remaining'**
  String timeLeft({required String duration});

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English (UK)'**
  String get languageEnglish;

  /// No description provided for @languageChinese.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get languageChinese;

  /// No description provided for @languageJapanese.
  ///
  /// In en, this message translates to:
  /// **'日本語'**
  String get languageJapanese;

  /// No description provided for @widgetDescription.
  ///
  /// In en, this message translates to:
  /// **'Tick off or add tasks in My Day or a Plain Tasks folder, or view MochaList.'**
  String get widgetDescription;

  /// No description provided for @daymarkWidgetDescription.
  ///
  /// In en, this message translates to:
  /// **'Days until or since a date.'**
  String get daymarkWidgetDescription;

  /// No description provided for @daymarkListWidgetDescription.
  ///
  /// In en, this message translates to:
  /// **'Selected entries in your chosen order.'**
  String get daymarkListWidgetDescription;

  /// No description provided for @meigenWidgetDescription.
  ///
  /// In en, this message translates to:
  /// **'Show a random saved quote.'**
  String get meigenWidgetDescription;

  /// No description provided for @widgetOpenCalico.
  ///
  /// In en, this message translates to:
  /// **'Open calico'**
  String get widgetOpenCalico;

  /// No description provided for @widgetChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a list or folder'**
  String get widgetChooseFolder;

  /// No description provided for @widgetSetup.
  ///
  /// In en, this message translates to:
  /// **'Choose a data folder in calico.'**
  String get widgetSetup;

  /// No description provided for @widgetDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'days until'**
  String get widgetDaysLeft;

  /// No description provided for @widgetDayLeft.
  ///
  /// In en, this message translates to:
  /// **'day until'**
  String get widgetDayLeft;

  /// No description provided for @widgetDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'days since'**
  String get widgetDaysAgo;

  /// No description provided for @widgetDayAgo.
  ///
  /// In en, this message translates to:
  /// **'day since'**
  String get widgetDayAgo;

  /// No description provided for @widgetPickPosition.
  ///
  /// In en, this message translates to:
  /// **'Position {n}'**
  String widgetPickPosition({required int n});

  /// No description provided for @calendarMonShort.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get calendarMonShort;

  /// No description provided for @calendarMonFull.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get calendarMonFull;

  /// No description provided for @calendarTueShort.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get calendarTueShort;

  /// No description provided for @calendarTueFull.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get calendarTueFull;

  /// No description provided for @calendarWedShort.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get calendarWedShort;

  /// No description provided for @calendarWedFull.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get calendarWedFull;

  /// No description provided for @calendarThuShort.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get calendarThuShort;

  /// No description provided for @calendarThuFull.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get calendarThuFull;

  /// No description provided for @calendarFriShort.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get calendarFriShort;

  /// No description provided for @calendarFriFull.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get calendarFriFull;

  /// No description provided for @calendarSatShort.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get calendarSatShort;

  /// No description provided for @calendarSatFull.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get calendarSatFull;

  /// No description provided for @calendarSunShort.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get calendarSunShort;

  /// No description provided for @calendarSunFull.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get calendarSunFull;

  /// No description provided for @calendarMonth1.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get calendarMonth1;

  /// No description provided for @calendarMonth2.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get calendarMonth2;

  /// No description provided for @calendarMonth3.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get calendarMonth3;

  /// No description provided for @calendarMonth4.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get calendarMonth4;

  /// No description provided for @calendarMonth5.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get calendarMonth5;

  /// No description provided for @calendarMonth6.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get calendarMonth6;

  /// No description provided for @calendarMonth7.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get calendarMonth7;

  /// No description provided for @calendarMonth8.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get calendarMonth8;

  /// No description provided for @calendarMonth9.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get calendarMonth9;

  /// No description provided for @calendarMonth10.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get calendarMonth10;

  /// No description provided for @calendarMonth11.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get calendarMonth11;

  /// No description provided for @calendarMonth12.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get calendarMonth12;

  /// No description provided for @daymarkReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get daymarkReset;

  /// No description provided for @daymarkResettable.
  ///
  /// In en, this message translates to:
  /// **'Resettable'**
  String get daymarkResettable;

  /// No description provided for @daymarkResetDone.
  ///
  /// In en, this message translates to:
  /// **'Reset “{title}”'**
  String daymarkResetDone({required String title});

  /// No description provided for @daymarkMoreOften.
  ///
  /// In en, this message translates to:
  /// **'More often'**
  String get daymarkMoreOften;

  /// No description provided for @daymarkLessOften.
  ///
  /// In en, this message translates to:
  /// **'Less often'**
  String get daymarkLessOften;

  /// No description provided for @daymarkShowAs.
  ///
  /// In en, this message translates to:
  /// **'Show as'**
  String get daymarkShowAs;

  /// No description provided for @daymarkStyleNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get daymarkStyleNumber;

  /// No description provided for @daymarkStyleBar.
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get daymarkStyleBar;

  /// No description provided for @daymarkStyleBlocks.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get daymarkStyleBlocks;

  /// No description provided for @daymarkDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daymarkDaily;

  /// No description provided for @daymarkWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get daymarkWeekly;

  /// No description provided for @daymarkUnitSeconds.
  ///
  /// In en, this message translates to:
  /// **'Seconds'**
  String get daymarkUnitSeconds;

  /// No description provided for @daymarkUnitMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get daymarkUnitMinutes;

  /// No description provided for @daymarkUnitHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get daymarkUnitHours;

  /// No description provided for @daymarkUnitDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get daymarkUnitDays;

  /// No description provided for @daymarkUnitWeeks.
  ///
  /// In en, this message translates to:
  /// **'Weeks'**
  String get daymarkUnitWeeks;

  /// No description provided for @daymarkUnitYears.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get daymarkUnitYears;

  /// No description provided for @daymarkEveryDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every day} other{Every {n} days}}'**
  String daymarkEveryDays({required int n});

  /// No description provided for @daymarkEveryWeeks.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every week} other{Every {n} weeks}}'**
  String daymarkEveryWeeks({required int n});

  /// No description provided for @daymarkEveryMonths.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every month} other{Every {n} months}}'**
  String daymarkEveryMonths({required int n});

  /// No description provided for @daymarkEveryYears.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every year} other{Every {n} years}}'**
  String daymarkEveryYears({required int n});

  /// No description provided for @daymarkEveryWeekday.
  ///
  /// In en, this message translates to:
  /// **'Every {days}'**
  String daymarkEveryWeekday({required String days});

  /// No description provided for @daymarkEveryWeeksOn.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every week} other{Every {n} weeks}} on {days}'**
  String daymarkEveryWeeksOn({required int n, required String days});

  /// No description provided for @daymarkWeekdayList.
  ///
  /// In en, this message translates to:
  /// **'{days} and {last}'**
  String daymarkWeekdayList({required String days, required String last});

  /// No description provided for @emojiChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose an emoji'**
  String get emojiChoose;

  /// No description provided for @emojiSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get emojiSearch;

  /// No description provided for @emojiNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No emoji found'**
  String get emojiNoneFound;

  /// No description provided for @emojiNone.
  ///
  /// In en, this message translates to:
  /// **'No emoji'**
  String get emojiNone;

  /// No description provided for @emojiSmileys.
  ///
  /// In en, this message translates to:
  /// **'Smileys'**
  String get emojiSmileys;

  /// No description provided for @emojiPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get emojiPeople;

  /// No description provided for @emojiNature.
  ///
  /// In en, this message translates to:
  /// **'Animals and nature'**
  String get emojiNature;

  /// No description provided for @emojiFood.
  ///
  /// In en, this message translates to:
  /// **'Food and drink'**
  String get emojiFood;

  /// No description provided for @emojiPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places and weather'**
  String get emojiPlaces;

  /// No description provided for @emojiActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get emojiActivities;

  /// No description provided for @emojiObjects.
  ///
  /// In en, this message translates to:
  /// **'Objects'**
  String get emojiObjects;

  /// No description provided for @emojiSymbols.
  ///
  /// In en, this message translates to:
  /// **'Symbols'**
  String get emojiSymbols;

  /// No description provided for @meigenLook.
  ///
  /// In en, this message translates to:
  /// **'Emoji, colour and pattern'**
  String get meigenLook;

  /// No description provided for @meigenPattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get meigenPattern;

  /// No description provided for @meigenNoPattern.
  ///
  /// In en, this message translates to:
  /// **'No pattern'**
  String get meigenNoPattern;

  /// No description provided for @patternDots.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get patternDots;

  /// No description provided for @patternStripes.
  ///
  /// In en, this message translates to:
  /// **'Stripes'**
  String get patternStripes;

  /// No description provided for @patternGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get patternGrid;

  /// No description provided for @patternWaves.
  ///
  /// In en, this message translates to:
  /// **'Waves'**
  String get patternWaves;

  /// No description provided for @patternConfetti.
  ///
  /// In en, this message translates to:
  /// **'Confetti'**
  String get patternConfetti;

  /// No description provided for @daymarkSecondsUntil.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{second until} other{seconds until}}'**
  String daymarkSecondsUntil({required int n});

  /// No description provided for @daymarkSecondsSince.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{second since} other{seconds since}}'**
  String daymarkSecondsSince({required int n});

  /// No description provided for @daymarkMinutesUntil.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{minute until} other{minutes until}}'**
  String daymarkMinutesUntil({required int n});

  /// No description provided for @daymarkMinutesSince.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{minute since} other{minutes since}}'**
  String daymarkMinutesSince({required int n});

  /// No description provided for @daymarkHoursUntil.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{hour until} other{hours until}}'**
  String daymarkHoursUntil({required int n});

  /// No description provided for @daymarkHoursSince.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{hour since} other{hours since}}'**
  String daymarkHoursSince({required int n});

  /// No description provided for @daymarkWeeksUntil.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{week until} other{weeks until}}'**
  String daymarkWeeksUntil({required int n});

  /// No description provided for @daymarkWeeksSince.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{week since} other{weeks since}}'**
  String daymarkWeeksSince({required int n});

  /// No description provided for @daymarkWeeksDaysUntil.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{week} other{weeks}} {days, plural, =1{1 day} other{{days} days}} until'**
  String daymarkWeeksDaysUntil({required int n, required int days});

  /// No description provided for @daymarkWeeksDaysSince.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{week} other{weeks}} {days, plural, =1{1 day} other{{days} days}} since'**
  String daymarkWeeksDaysSince({required int n, required int days});

  /// No description provided for @daymarkYearsUntil.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{year until} other{years until}}'**
  String daymarkYearsUntil({required int n});

  /// No description provided for @daymarkYearsSince.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{year since} other{years since}}'**
  String daymarkYearsSince({required int n});

  /// No description provided for @daymarkYearsDaysUntil.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{year} other{years}} {days, plural, =1{1 day} other{{days} days}} until'**
  String daymarkYearsDaysUntil({required int n, required int days});

  /// No description provided for @daymarkYearsDaysSince.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{year} other{years}} {days, plural, =1{1 day} other{{days} days}} since'**
  String daymarkYearsDaysSince({required int n, required int days});
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
