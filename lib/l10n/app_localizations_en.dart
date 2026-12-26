// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get widgetNoDaymarksYet => 'No entries yet';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get widgetOpenDaymark => 'Open Daymark';

  @override
  String get widgetChooseDaymarks => 'Choose entries';

  @override
  String get widgetChooseADaymark => 'Choose an entry';

  @override
  String get commonSave => 'Save';

  @override
  String widgetSelectedPosition({required int n}) {
    return 'Selected, position $n';
  }

  @override
  String get widgetCannotReadTheFileOpenCalico =>
      'Cannot read the file. Open calico to check it.';

  @override
  String get widgetChooseAnotherDaymark => 'Choose another entry';

  @override
  String get widgetChooseOtherDaymarks => 'Change selection';

  @override
  String get widgetFolderPickerAlreadyOpen => 'Folder picker already open';

  @override
  String get widgetPicturePickerAlreadyOpen => 'Picture picker already open';

  @override
  String get widgetInternalStorage => 'Internal storage/';

  @override
  String get widgetFolderIsNotEmpty => 'Folder is not empty';

  @override
  String widgetCouldNotRemove({required String name}) {
    return 'Could not remove “$name”.';
  }

  @override
  String get widgetDataFolderUnavailable => 'Data folder unavailable';

  @override
  String get widgetThatPictureCouldNotBeRead =>
      'That picture could not be read.';

  @override
  String get widgetThatPictureIsTooLarge => 'Image too large.';

  @override
  String get widgetNoQuotesYetTheFirstLine => 'No quotes yet';

  @override
  String get tasksMyDay => 'My Day';

  @override
  String get widgetOpenMochaListInCalicoOnceTo =>
      'Open MochaList once in calico.';

  @override
  String get widgetMochaListFileNotFound => 'MochaList file not found.';

  @override
  String get widgetOpenPlainTasksInCalicoOnce =>
      'Open Plain Tasks once in calico.';

  @override
  String get widgetTasksFileNotFound => 'Tasks file not found.';

  @override
  String widgetOutOf5Stars({required String rating}) {
    return '$rating out of 5 stars';
  }

  @override
  String get widgetMyList => 'My list';

  @override
  String get widgetUntitled => 'Untitled';

  @override
  String widgetNothingInYetTapToAdd({required String name}) {
    return 'No tasks in “$name”. Tap + to add one.';
  }

  @override
  String get widgetNoTasksYet => 'No tasks';

  @override
  String get widgetAllDone => 'All done ✓';

  @override
  String get widgetYourListIsEmpty => 'Empty list';

  @override
  String get mediaInProgress => 'In progress';

  @override
  String get mediaWishList => 'Wish list';

  @override
  String get widgetNothingInProgressOrOnThe =>
      'No titles in progress or on your wish list';

  @override
  String get widgetAddATask => 'Add a task';

  @override
  String get widgetTasksFirstOpen => 'Open Plain Tasks in calico once first.';

  @override
  String get widgetTheTasksFileCouldNotBe =>
      'The tasks file could not be read. Open calico to check it.';

  @override
  String get widgetNewTask => 'New task';

  @override
  String widgetAddTo({required String folder}) {
    return 'Add to “$folder”';
  }

  @override
  String get widgetWhatNeedsDoing => 'Task name';

  @override
  String get widgetCouldNotAddTheTaskOpen =>
      'Could not add the task. Open calico to check the file.';

  @override
  String get commonAdd => 'Add';

  @override
  String get widgetShowOnTheWidget => 'Show on the widget';

  @override
  String get widgetAListOrAFolderInside => 'A list, or a folder inside one';

  @override
  String get widgetThisFileHasNoListsYet => 'No lists in this file.';

  @override
  String get commonClose => 'Close';

  @override
  String get commonClear => 'Clear';

  @override
  String get kronoDataFileUnavailable => 'Data file unavailable';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonDataFolder => 'Data folder';

  @override
  String get kronoKronoblokSettings => 'Kronoblok settings';

  @override
  String get kronoDay => 'Day';

  @override
  String get kronoWeek => 'Week';

  @override
  String get commonTags => 'Tags';

  @override
  String get commonToday => 'Today';

  @override
  String get kronoPreviousDay => 'Previous day';

  @override
  String get kronoPreviousWeek => 'Previous week';

  @override
  String get kronoNextDay => 'Next day';

  @override
  String get kronoNextWeek => 'Next week';

  @override
  String get kronoTrackedThisWeek => 'Tracked this week';

  @override
  String get kronoWhereTheTimeWent => 'Time breakdown';

  @override
  String get kronoUnknownTag => 'Unknown tag';

  @override
  String get kronoYourPalette => 'Palette';

  @override
  String get commonNewTag => 'New tag';

  @override
  String get kronoStarterSets => 'Starter sets';

  @override
  String get kronoAddAReadyMadeGroupOf => 'Add preset tags to the palette.';

  @override
  String kronoAddedTheTags({required String name}) {
    return 'Added the “$name” tags';
  }

  @override
  String kronoArchived({required int n}) {
    return 'Archived ($n)';
  }

  @override
  String get commonRestoreTag => 'Restore tag';

  @override
  String get commonEnterAName => 'Enter a name';

  @override
  String get kronoEnterASixDigitHexColour => 'Enter a six-digit hex colour';

  @override
  String get commonEditTag => 'Edit tag';

  @override
  String get commonName => 'Name';

  @override
  String get kronoHexColour => 'Hex colour';

  @override
  String get kronoPresets => 'Presets';

  @override
  String colourValue({required String hex}) {
    return 'Colour $hex';
  }

  @override
  String get commonArchive => 'Archive';

  @override
  String get commonDataFile => 'Data file';

  @override
  String get commonReload => 'Reload';

  @override
  String daymarkDaysSince({required String date, required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString days since $date';
  }

  @override
  String get daymarkNoRecordYet => 'No record yet';

  @override
  String get daymarkRecordNow => 'Record now';

  @override
  String get daymarkYourDaymarkFileIsMissing => 'Your Daymark file is missing.';

  @override
  String get daymarkThatTimeIsStillToCome => 'Choose a time no later than now.';

  @override
  String get commonEnterATitle => 'Enter a title.';

  @override
  String get daymarkAddDaymark => 'Add entry';

  @override
  String get daymarkEditDaymark => 'Edit entry';

  @override
  String get daymarkCountDays => 'Count days';

  @override
  String get daymarkToOrFromADate => 'Specific date';

  @override
  String get daymarkSinceILastDidIt => 'Since last time';

  @override
  String get commonTitle => 'Title';

  @override
  String get daymarkRepeat => 'Repeat';

  @override
  String get daymarkWhenTheDayIsOver => 'When the day is over';

  @override
  String get daymarkCountTheFirstDay => 'Include the first day';

  @override
  String get daymarkEmoji => 'Emoji';

  @override
  String get daymarkPicture => 'Picture';

  @override
  String get daymarkRemovePicture => 'Remove picture';

  @override
  String get commonColour => 'Colour';

  @override
  String get daymarkNoColour => 'No colour';

  @override
  String get commonMixAColour => 'Mix a colour';

  @override
  String get daymarkNeverRepeat => 'Never repeat';

  @override
  String get daymarkMonthly => 'Monthly';

  @override
  String get daymarkYearly => 'Yearly';

  @override
  String get daymarkKeepCounting => 'Count days since';

  @override
  String get daymarkDay1 => 'Day 1';

  @override
  String daymarkIncludingToday({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString days including today';
  }

  @override
  String daymarkDaysLeft({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$nString days until',
      one: '1 day until',
    );
    return '$_temp0';
  }

  @override
  String daymarkOrdinal({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return 'Day $nString';
  }

  @override
  String daymarkDaysAgo({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$nString days since',
      one: '1 day since',
    );
    return '$_temp0';
  }

  @override
  String get daymarkInvalidEntry => 'Invalid entry';

  @override
  String get daymarkUpdateCalicoToOpenThisDaymark =>
      'Update calico to open this Daymark file. The original is unchanged.';

  @override
  String get daymarkDuplicateIdentifiers => 'Duplicate identifiers';

  @override
  String get daymarkUnsupported => 'Unsupported';

  @override
  String get daymarkCannotReadTheDaymarkFileIt =>
      'Cannot read the Daymark file. It has been preserved.';

  @override
  String get daymarkHowManyDaysUntilThenHow =>
      'Add a date or log the last time you did something.';

  @override
  String get daymarkComingUp => 'Upcoming';

  @override
  String get daymarkLookingBack => 'Past';

  @override
  String daymarkRecorded({required String title}) {
    return 'Recorded “$title”';
  }

  @override
  String get daymarkNothingArchived => 'No archived entries';

  @override
  String get commonRestore => 'Restore';

  @override
  String get daymarkDeleteDaymark => 'Delete entry?';

  @override
  String daymarkWillBeDeleted({required String title}) {
    return '“$title” will be deleted.';
  }

  @override
  String daymarkDeleteHistory({required int n, required String title}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'all $n records',
      one: 'its only record',
    );
    return 'Delete “$title” and $_temp0?';
  }

  @override
  String daymarkDeleted({required String title}) {
    return 'Deleted “$title”';
  }

  @override
  String get daymarkThisDaymarkWasDeleted => 'Entry deleted';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDelete => 'Delete';

  @override
  String daymarkTodayIsDay({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return 'Today is day $nString';
  }

  @override
  String daymarkDaysToday({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString days elapsed';
  }

  @override
  String get daymarkNextMilestone => 'Next milestone';

  @override
  String daymarkDay({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return 'Day $nString';
  }

  @override
  String daymarkDayCount({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$nString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get daymarkRepeats => 'Repeats';

  @override
  String daymarkFrom({required String date}) {
    return 'From $date';
  }

  @override
  String get daymarkAverageInterval => 'Average interval';

  @override
  String get daymarkLongestInterval => 'Longest interval';

  @override
  String get commonHistory => 'History';

  @override
  String get daymarkDeletedARecord => 'Deleted a record';

  @override
  String get daymarkEditRecord => 'Edit record';

  @override
  String get mediaYourMochaListDatabaseIsMissing =>
      'Your MochaList database is missing.';

  @override
  String get mediaOpenAMochaListDatabaseFirst =>
      'Open a MochaList database first.';

  @override
  String get mediaFinished => 'Finished';

  @override
  String get mediaOnHold => 'On hold';

  @override
  String get mediaDropped => 'Dropped';

  @override
  String get mediaInvalidTag => 'Invalid tag';

  @override
  String get mediaBook => 'Book';

  @override
  String get mediaPlay => 'Play';

  @override
  String get mediaStageShow => 'Stage show';

  @override
  String get mediaMusical => 'Musical';

  @override
  String get mediaFilm => 'Film';

  @override
  String get mediaAnime => 'Anime';

  @override
  String get mediaTVDrama => 'TV drama';

  @override
  String get mediaOther => 'Other';

  @override
  String get mediaUpdateCalicoToOpenThisMochaList =>
      'Update calico to open this MochaList file. The original is unchanged.';

  @override
  String get mediaInvalidOrDuplicateIdentifiers =>
      'Invalid or duplicate identifiers';

  @override
  String get mediaCannotReadMochaListDataTheFile =>
      'Cannot read MochaList data. The file has been preserved.';

  @override
  String get mediaDeleteEntry => 'Delete entry?';

  @override
  String mediaWillBeRemovedFromYourList({required String title}) {
    return '“$title” will be removed from your list.';
  }

  @override
  String mediaMovedTo({required String status}) {
    return 'Moved to $status';
  }

  @override
  String get commonMore => 'More';

  @override
  String get mediaAddEntry => 'Add entry';

  @override
  String get mediaFindAnEntry => 'Find an entry…';

  @override
  String get mediaGroupEntries => 'Group entries';

  @override
  String get mediaGroupByStatus => 'Group by status';

  @override
  String get mediaGroupByTag => 'Group by tag';

  @override
  String get mediaEverything => 'Everything';

  @override
  String get mediaNothingMatches => 'Nothing matches';

  @override
  String get mediaSearchHelp => 'Try another search or clear the tag filter.';

  @override
  String get mediaYourListIsEmpty => 'No titles yet';

  @override
  String get mediaAddSomethingYouDLikeTo =>
      'Add a title to track its status and rating.';

  @override
  String get mediaUntagged => 'Untagged';

  @override
  String get mediaEntryActions => 'Entry actions';

  @override
  String get mediaMoveTo => 'Move to';

  @override
  String get mediaRating => 'Rating';

  @override
  String get mediaUnrated => 'Unrated';

  @override
  String mediaOutOf5({required String rating}) {
    return '$rating out of 5';
  }

  @override
  String get mediaEnterATitleAndChooseA => 'Enter a title and choose a tag.';

  @override
  String get mediaEditEntry => 'Edit entry';

  @override
  String get commonTag => 'Tag';

  @override
  String get commonStatus => 'Status';

  @override
  String get mediaRatingTapOrSlide => 'Rating · tap or slide';

  @override
  String mediaRating5({required String rating}) {
    return 'Rating · $rating / 5';
  }

  @override
  String get mediaClearRating => 'Clear rating';

  @override
  String get commonNotes => 'Notes';

  @override
  String get commonAddTag => 'Add tag';

  @override
  String get mediaTapATagToRenameIt =>
      'Tap a tag to rename it. Archived tags stay on existing entries only.';

  @override
  String get commonArchived => 'Archived';

  @override
  String get commonArchiveTag => 'Archive tag';

  @override
  String get commonATagWithThisNameAlready =>
      'A tag with this name already exists';

  @override
  String get meigenYourMeigenFileIsMissing => 'Your Meigen file is missing.';

  @override
  String get meigenALineWasSavedLessThan =>
      'Less than an hour since the last entry. Your draft is still here.';

  @override
  String meigenCopySkipped({required String name}) {
    return 'A sync-conflict copy couldn\'t be read, so its lines aren\'t shown. It is still in your folder: $name';
  }

  @override
  String get meigenThisLineWasDeleted => 'This line was deleted.';

  @override
  String get meigenWriteSomethingFirst => 'Enter some text.';

  @override
  String get meigenKeepItToOneLine => 'Enter one line only.';

  @override
  String meigenYourLineWasnTSaved({required String error}) {
    return '$error Your line wasn\'t saved.';
  }

  @override
  String get meigenPublish => 'Publish quote';

  @override
  String get meigenReopenMeigenToWriteYourNext =>
      'Reopen Meigen to write another line.';

  @override
  String meigenNextDated({required String date, required String time}) {
    return 'Next entry available $date at $time';
  }

  @override
  String get meigenKeepItToOneLineThe => 'You can only paste one line.';

  @override
  String get meigenOneLine => 'Write a line';

  @override
  String get meigenDeleteLine => 'Delete line?';

  @override
  String get commonThisCannotBeUndone => 'This cannot be undone.';

  @override
  String tasksCouldNotReloadTheFile({required String error}) {
    return 'Could not reload the file. $error';
  }

  @override
  String tasksLineWasKeptAsTextIt({required int n}) {
    return 'Line $n was kept as text. It wasn\'t recognised as a task or heading.';
  }

  @override
  String tasksLineHasAnUnrecognisedDueDate({required int n}) {
    return 'Line $n has an unrecognised due date.';
  }

  @override
  String get tasksParentNotFound => 'Parent not found';

  @override
  String get tasksParentReferenceIsAmbiguous => 'Parent reference is ambiguous';

  @override
  String get tasksNoParentInThisSection => 'No parent in this section';

  @override
  String get tasksCircularDependency => 'Circular dependency';

  @override
  String tasksLine({required int n, required String warning}) {
    return 'Line $n — $warning';
  }

  @override
  String get tasksEnterANameOnOneLine => 'Enter a name on one line.';

  @override
  String get tasksThereAreThreeHeadingLevels =>
      'There are three heading levels.';

  @override
  String taskCount({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String get tasksNothingLeftToTickOff => 'No tasks to mark as done';

  @override
  String taskCompletedCount({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ticked off $n tasks',
      one: 'Ticked off 1 task',
    );
    return '$_temp0';
  }

  @override
  String taskDeletedCount({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Deleted $n tasks',
      one: 'Deleted 1 task',
    );
    return '$_temp0';
  }

  @override
  String taskMoveCount({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Move $n tasks to…',
      one: 'Move 1 task to…',
    );
    return '$_temp0';
  }

  @override
  String get tasksNewFolder => 'New folder';

  @override
  String get tasksMakeOneAndMoveTheTasks =>
      'Make one and move the tasks into it';

  @override
  String taskMovedCount({required int n, required String name}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Moved $n tasks',
      one: 'Moved 1 task',
    );
    return '$_temp0 to “$name”';
  }

  @override
  String get tasksEnterANameThatNoOther =>
      'A list with this name already exists.';

  @override
  String get taskInvalidFolderName =>
      'Enter a name on one line, without \"=\".';

  @override
  String get tasksPutItInside => 'Put it inside';

  @override
  String get tasksNothingMakeItANewList => 'Nothing: make it a new list';

  @override
  String tasksNewListNamed({required String name}) {
    return 'New list — $name';
  }

  @override
  String tasksLocation({required String path}) {
    return 'Location — $path';
  }

  @override
  String get tasksCreateAndMove => 'Create and move';

  @override
  String tasksCouldNotReopenTheFile({required String error}) {
    return 'Could not reopen the file. $error';
  }

  @override
  String get tasksEditFile => 'Edit file';

  @override
  String get tasksSaveChanges => 'Save changes';

  @override
  String get tasksAddList => 'Add list';

  @override
  String get tasksAddFolder => 'Add folder';

  @override
  String get tasksAddSubfolder => 'Add subfolder';

  @override
  String get commonCreate => 'Create';

  @override
  String get tasksRenameList => 'Rename list';

  @override
  String get tasksRenameFolder => 'Rename folder';

  @override
  String get commonRename => 'Rename';

  @override
  String tasksDelete({required String name}) {
    return 'Delete “$name”?';
  }

  @override
  String tasksThisIsEmpty({required String kind}) {
    return 'This $kind is empty.';
  }

  @override
  String tasksThisAlsoDeletesTheFoldersAnd({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tasks',
      one: '1 task',
    );
    return 'This also deletes the folders and $_temp0 inside.';
  }

  @override
  String tasksDeleteOrKeep({required int n, required String parent}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tasks inside. Keep them',
      one: '1 task inside. Keep it',
    );
    return '$_temp0 in “$parent” or delete as well?';
  }

  @override
  String get tasksKeepTasks => 'Keep tasks';

  @override
  String get tasksDeleteAll => 'Delete all';

  @override
  String get tasksAll => 'All tasks';

  @override
  String get tasksUpcoming => 'Upcoming';

  @override
  String get tasksCompleted => 'Completed';

  @override
  String get tasksYourLists => 'Your lists';

  @override
  String get tasksAllLists => 'All lists';

  @override
  String get tasksOpenATextFile => 'Open a text file';

  @override
  String get tasksCreateATextFile => 'Create a text file';

  @override
  String get tasksUndoLastChange => 'Undo last change';

  @override
  String get tasksStopSelecting => 'Stop selecting';

  @override
  String commonSelected({required int n}) {
    return '$n selected';
  }

  @override
  String get tasksMoveToFolder => 'Move to folder';

  @override
  String get tasksMarkDone => 'Mark done';

  @override
  String get tasksDeleteSelected => 'Delete selected';

  @override
  String get tasksLists => 'Lists';

  @override
  String get tasksReloadFile => 'Reload file';

  @override
  String get tasksToDo => 'To do';

  @override
  String get tasksWaiting => 'Waiting';

  @override
  String get tasksDone => 'Done';

  @override
  String get tasksFindATask => 'Find a task…';

  @override
  String fileNoteCount({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n file notes',
      one: '1 file note',
    );
    return '$_temp0';
  }

  @override
  String get tasksFileNotes => 'File notes';

  @override
  String get tasksUnsavedPreview => 'Unsaved preview';

  @override
  String get tasksNoTasksInThisView => 'No tasks in this view';

  @override
  String get tasksNoMatchingTasks => 'No matching tasks.';

  @override
  String get tasksSearchLooksAtTaskTitlesAnd =>
      'Search looks at task titles and section names.';

  @override
  String tasksAfter({required String title}) {
    return 'After “$title”';
  }

  @override
  String tasksReminderDated({required String date}) {
    return 'Reminder · $date';
  }

  @override
  String get tasksNotDone => 'Not done';

  @override
  String get commonUnselect => 'Unselect';

  @override
  String get commonSelect => 'Select';

  @override
  String get tasksMarkNotDone => 'Mark not done';

  @override
  String tasksAddIn({required String kind, required String name}) {
    return 'Add $kind in “$name”';
  }

  @override
  String tasksOptionsFor({required String name}) {
    return 'Options for “$name”';
  }

  @override
  String get tasksDeleteList => 'Delete list';

  @override
  String get tasksDeleteFolder => 'Delete folder';

  @override
  String get tasksTheFileChangedOutsideTheApp =>
      'The file changed outside the app. Reload it before making this change.';

  @override
  String get commonTomorrow => 'Tomorrow';

  @override
  String get commonYesterday => 'Yesterday';

  @override
  String tasksTime({required String label}) {
    return '$label time';
  }

  @override
  String get tasksTheTimeIsSavedWithThe =>
      'Saves the reminder time without sending a notification.';

  @override
  String get commonNone => 'None';

  @override
  String tasksClear({required String label}) {
    return 'Clear $label';
  }

  @override
  String get commonChooseFolder => 'Choose folder';

  @override
  String get tasksNewList => 'New list';

  @override
  String get tasksNewSubfolder => 'New subfolder';

  @override
  String get tasksEnterATitleWithoutSemicolonsOr =>
      'Enter a title without semicolons or line breaks.';

  @override
  String get tasksCouldNotSavePleaseTryAgain =>
      'Could not save. Please try again.';

  @override
  String get tasksAddTask => 'Add task';

  @override
  String get tasksEditTask => 'Edit task';

  @override
  String get tasksDescription => 'Description';

  @override
  String get tasksNotesLinksDetails => 'Notes, links, details…';

  @override
  String get tasksWhereThisTaskGoes => 'Where this task goes';

  @override
  String get tasksMoveThisTaskToAnotherFolder =>
      'Move this task to another folder';

  @override
  String get tasksDue => 'Due';

  @override
  String get tasksReminder => 'Reminder';

  @override
  String get tasksStars => 'Stars';

  @override
  String tasksStarCount({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get tallyYourTallyFileIsMissing => 'Your Tally file is missing.';

  @override
  String get tallyEnterANumberSuchAs2 => 'Enter a number, such as 2 or 0.5.';

  @override
  String get tallyInvalidAmount => 'Invalid amount';

  @override
  String get tallyInvalidCounter => 'Invalid counter';

  @override
  String get tallyUpdateCalicoToOpenThisTally =>
      'Update calico to open this Tally file. The original is unchanged.';

  @override
  String get tallyCannotReadTheTallyFileIt =>
      'Cannot read the Tally file. It has been preserved.';

  @override
  String get tallyAddCounter => 'Add counter';

  @override
  String get tallyNoCountersYet => 'No counters yet';

  @override
  String tallyToday({required String amount}) {
    return '$amount today';
  }

  @override
  String tallySubtract({required String amount}) {
    return 'Subtract $amount';
  }

  @override
  String tallyAdd({required String amount}) {
    return 'Add $amount';
  }

  @override
  String get tallyEnterAnAmount => 'Enter an amount.';

  @override
  String get tallyDeleteCounter => 'Delete counter?';

  @override
  String tallyAndItsEntireHistoryWillBe({required String name}) {
    return '“$name” and its entire history will be deleted.';
  }

  @override
  String get tallyThisCounterWasDeleted => 'This counter was deleted';

  @override
  String get tallyAllTime => 'All time';

  @override
  String get tallyTakeAway => 'Take away';

  @override
  String get tallyThisWeek => 'This week';

  @override
  String get tallyThisMonth => 'This month';

  @override
  String get tallyDeletedAChange => 'History entry deleted';

  @override
  String get tallyEnterAName => 'Enter a name.';

  @override
  String get tallyTheStepMustBeMoreThan => 'The step must be more than zero.';

  @override
  String get tallyEditCounter => 'Edit counter';

  @override
  String get tallyStepSize => 'Step size';

  @override
  String get tallyUnitOptional => 'Unit (optional)';

  @override
  String get tallyEditChange => 'Edit change';

  @override
  String get tallyAmount => 'Amount';

  @override
  String get tallyEnterAnAmountOrDeleteThe =>
      'Enter an amount or delete this entry.';

  @override
  String get sharedInvalidDate => 'Invalid date';

  @override
  String get sharedInvalidTimestamp => 'Invalid timestamp';

  @override
  String sharedH({required String hours}) {
    return '$hours h';
  }

  @override
  String sharedMin({required String minutes}) {
    return '$minutes min';
  }

  @override
  String sharedS({required String s}) {
    return 'S $s%';
  }

  @override
  String sharedL({required String l}) {
    return 'L $l%';
  }

  @override
  String get sharedSaturationAndLightness => 'Saturation and lightness';

  @override
  String colourDescription({required String l, required String s}) {
    return '$s percent saturation, $l percent lightness';
  }

  @override
  String get sharedHue => 'Hue';

  @override
  String sharedDegrees({required String h}) {
    return '$h degrees';
  }

  @override
  String get kronoTapBlocksToSelect => 'Tap blocks to select';

  @override
  String kronoBlockSelection({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n blocks selected',
      one: '1 block selected',
    );
    return '$_temp0 · choose a tag';
  }

  @override
  String get kronoAlsoSelectEveryBlockBetweenThe =>
      'Include all blocks in between';

  @override
  String get kronoRange => 'Range';

  @override
  String get kronoSelectTheWholeDay => 'Select the whole day';

  @override
  String get kronoAll => 'All';

  @override
  String get kronoCancelSelection => 'Cancel selection';

  @override
  String get kronoEraser => 'Eraser';

  @override
  String get travelTransit => 'Transit';

  @override
  String get travelTapWhenYouLeave => 'Tap when you leave';

  @override
  String get travelSetUp => 'Set up';

  @override
  String get travelFlight => 'Flight';

  @override
  String get travelTrain => 'Train';

  @override
  String get travelBus => 'Bus';

  @override
  String get travelBoat => 'Boat';

  @override
  String get travelCar => 'Car';

  @override
  String get travelOther => 'Other';

  @override
  String get travelFrom => 'From';

  @override
  String get travelTo => 'To';

  @override
  String get travelWhereTo => 'Where to?';

  @override
  String get travelWhereFrom => 'Where from?';

  @override
  String get travelCity => 'City';

  @override
  String get travelSameTime => 'Same time';

  @override
  String get travelDifference => 'Time difference';

  @override
  String get travelFlightTime => 'Flight time';

  @override
  String get travelTime => 'Travel time';

  @override
  String get travelNotSet => 'Not set';

  @override
  String get travelLeaves => 'Leaves';

  @override
  String get travelTimeZone => 'Time zone';

  @override
  String get travelLands => 'Lands';

  @override
  String get travelArrives => 'Arrives';

  @override
  String get travelLess => 'Less';

  @override
  String get travelMore => 'More';

  @override
  String get travelEarlier => 'Earlier';

  @override
  String get travelLater => 'Later';

  @override
  String get travelRemove => 'Remove';

  @override
  String get travelDone => 'Done';

  @override
  String travelHoursMinutes({required String hours, required int minutes}) {
    return '$hours $minutes min';
  }

  @override
  String travelRoute({required String from, required String to}) {
    return '$from to $to';
  }

  @override
  String travelInZone({required String place, required String zone}) {
    return '$place, $zone';
  }

  @override
  String travelDates({required String from, required String to}) {
    return '$from to $to';
  }

  @override
  String travelAfterLeaving({required String time, required String tag}) {
    return '$time after leaving, $tag';
  }

  @override
  String travelUse({required String name}) {
    return 'Use “$name”';
  }

  @override
  String get travelClash => 'This overlaps another journey.';

  @override
  String get kronoInvalidEventHeader => 'Invalid event header';

  @override
  String get kronoInvalidSlot => 'Invalid slot';

  @override
  String get kronoUnknownChange => 'Unknown change';

  @override
  String get kronoEmptyEvent => 'Empty event';

  @override
  String kronoCannotReadTheOriginalIsUnchanged({required String name}) {
    return 'Cannot read $name. The original is unchanged.';
  }

  @override
  String get kronoEveryday => 'Everyday';

  @override
  String get kronoSleep => 'Sleep';

  @override
  String get kronoWork => 'Work';

  @override
  String get kronoFood => 'Food';

  @override
  String get presetMove => 'Move';

  @override
  String get kronoLife => 'Life';

  @override
  String get kronoRest => 'Rest';

  @override
  String get kronoFocus => 'Focus';

  @override
  String get kronoDeepWork => 'Deep work';

  @override
  String get kronoLearning => 'Learning';

  @override
  String get kronoCreating => 'Creating';

  @override
  String get kronoAdmin => 'Admin';

  @override
  String get kronoBreak => 'Break';

  @override
  String get fileThisFileChangedOutsideTheApp =>
      'This file changed outside the app. Reload before saving.';

  @override
  String get fileFileError => 'File error.';

  @override
  String fileTheSystemRefusedTheRequest({required String code}) {
    return 'The system refused the request ($code).';
  }

  @override
  String get fileTheFileIsNotInA =>
      'The file is not in a format this app understands.';

  @override
  String get fileInvalidRelativeDataPath => 'Invalid relative data path';

  @override
  String get fileDataFolderIsUnavailable => 'Data folder is unavailable';

  @override
  String get fileRefusingToRemoveALink => 'Refusing to remove a link';

  @override
  String get fileThatPictureIsLargerThan20 =>
      'That picture is larger than 20 MB.';

  @override
  String get fileChooseAJPEGPNGWebPGIF =>
      'Choose a JPEG, PNG, WebP, GIF or BMP picture.';

  @override
  String get reminderTitle => 'Kronoblok reminder';

  @override
  String reminderBody({required String time}) {
    return 'Log your activities since $time.';
  }

  @override
  String reminderMinutes({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get reminder1Hour => '1 hour';

  @override
  String reminderHours({required String hours}) {
    return '$hours hours';
  }

  @override
  String reminderNextDate({required String date, required String time}) {
    return 'Next reminder around $time on $date';
  }

  @override
  String get reminderReminders => 'Reminders';

  @override
  String get reminderANudgeToFillInWhat => 'Remind me to log my time';

  @override
  String reminderEvery({required String interval}) {
    return 'Every $interval';
  }

  @override
  String reminderH({required int n}) {
    return '$n h';
  }

  @override
  String get reminder30Minutes => '30 minutes';

  @override
  String get reminder24Hours => '24 hours';

  @override
  String get reminderNotificationsAreOffForCalicoReminders =>
      'Notifications are off for calico. Reminders won\'t appear.';

  @override
  String get reminderOpenNotificationSettings => 'Open notification settings';

  @override
  String get reminderOnThisComputerRemindersWorkWhile =>
      'Reminders work while calico is open or minimised.';

  @override
  String get fileCannotReadTheKronoblokDatabaseThe =>
      'Cannot read the Kronoblok database. The file has been preserved.';

  @override
  String get fileUnsupportedKronoblokFormatTheFilesHave =>
      'Unsupported Kronoblok format. The files have been preserved.';

  @override
  String fileCannotReadKronoblokDataForThe({required String month}) {
    return 'Cannot read Kronoblok data for $month. The original is unchanged.';
  }

  @override
  String get fileTheMonthlyDataPathIsNot =>
      'The monthly data path is not a folder.';

  @override
  String get fileMonthlyHistoryExistsButItsSettings =>
      'Monthly history exists but its settings file is missing. Restore the settings file first.';

  @override
  String get fileAMonthlyHistoryFileIsMissing =>
      'A monthly history file is missing. Restore it before continuing.';

  @override
  String get fileYourDataFileIsMissingChoose =>
      'Your data file is missing. Choose its folder again.';

  @override
  String get fileYourDataFileIsMissing => 'Your data file is missing.';

  @override
  String get fileOpenADataFileFirst => 'Open a data file first.';

  @override
  String get fileAnActivityEditMustStayWithin =>
      'An activity edit must stay within one month.';

  @override
  String get homeTheme => 'Theme';

  @override
  String get homeOnePaletteForAllSixTools => 'Applies to all tools.';

  @override
  String homeWhichFileShouldOpen({required String app}) {
    return 'Which file should $app open?';
  }

  @override
  String get homeSeveralFilesWereFoundYourChoice =>
      'Several files found. This choice will be saved for this folder.';

  @override
  String get homeKronoblok => 'Time log in 30-minute blocks';

  @override
  String get homePlainTasks => 'To-do lists';

  @override
  String get homeMochaList => 'Reading and viewing log';

  @override
  String get homeDaymark => 'Countdowns';

  @override
  String get homeTally => 'Counters';

  @override
  String get homeMeigen => 'Publish a quote!';

  @override
  String get homeNotChosenYet => 'Not chosen yet';

  @override
  String get homeYourFilesStayInYourFolder =>
      'Data is saved as plain text and JSON.';

  @override
  String get homeHome => 'Home';

  @override
  String get homeMenu => 'Menu';

  @override
  String get homeChooseWhereYourDataLives => 'Choose a data folder';

  @override
  String get storageIntro =>
      'Each tool saves its own files. You can use an existing synced folder.';

  @override
  String get homeChooseDataFolder => 'Choose data folder';

  @override
  String get homeDismiss => 'Dismiss';

  @override
  String get homeChangeFolder => 'Change folder';

  @override
  String get homeReloadFolder => 'Reload folder';

  @override
  String get homeNoFolderChosen => 'No folder chosen';

  @override
  String get homeChooseTheFolderWithYourData =>
      'Choose an existing data folder or an empty folder.';

  @override
  String get homeThisFolderIsEmpty => 'This folder is empty';

  @override
  String get storageFirstUse =>
      'Files are created when you first open each tool.';

  @override
  String get themeLavenderHaze => 'Lavender Haze';

  @override
  String get themePaleLilacAndDeepVioletDreamy => 'Lilac and violet';

  @override
  String get themeDesertRose => 'Desert Rose';

  @override
  String get themeDustyRoseAndBurgundySoftAnd => 'Dusty pink and burgundy';

  @override
  String get themeOceanDepths => 'Ocean Depths';

  @override
  String get themeCalmNavyAndTealSeriousFocused => 'Navy and teal';

  @override
  String get themeSunsetBoulevard => 'Sunset Boulevard';

  @override
  String get themeWarmOrangeAndSandEnergetic => 'Orange and sand';

  @override
  String get themeForestCanopy => 'Forest Canopy';

  @override
  String get themeDeepGreensOnIvoryQuietEarthy => 'Dark green and ivory';

  @override
  String get themeModernMinimalist => 'Modern Minimalist';

  @override
  String get themeGreysOnlyVeryCleanLittlePersonality => 'Greyscale';

  @override
  String get themeGoldenHour => 'Golden Hour';

  @override
  String get themeMustardAndChocolateCosyAutumnal => 'Mustard and dark brown';

  @override
  String get themeArcticFrost => 'Arctic Frost';

  @override
  String get themeIcyBlueAndSteelCrispClinical => 'Ice blue and steel grey';

  @override
  String get themeBotanicalGarden => 'Botanical Garden';

  @override
  String get themeFernMarigoldTerracottaLively =>
      'Fern green, marigold and terracotta';

  @override
  String get themeTechInnovation => 'Tech Innovation';

  @override
  String get themeDarkWithElectricBlueBoldTechy => 'Dark with bright blue';

  @override
  String get themeMidnightGalaxy => 'Midnight Galaxy';

  @override
  String get themeDeepPurpleDarkModeDramatic => 'Dark purple';

  @override
  String get themePebblePaper => 'Pebble & Paper';

  @override
  String get themeCreamInkAndAWarmClay => 'Cream, ink and terracotta';

  @override
  String get themeMidnightMocha => 'Midnight Mocha';

  @override
  String get themeDesertRoseAfterDarkForNight => 'Dark version of Desert Rose';

  @override
  String get themeSageNotebook => 'Sage Notebook';

  @override
  String get themeSoftGreensLikeAPaperPlanner => 'Sage green';

  @override
  String get themePaperInk => 'Paper & Ink';

  @override
  String get themeBlackAndWhiteWithOneRed => 'Black, white and red';

  @override
  String get themeCitrusGrove => 'Citrus Grove';

  @override
  String get themeSunnyCreamAndOrangeCheerful => 'Cream and orange';

  @override
  String get themeNordicFjord => 'Nordic Fjord';

  @override
  String get themeMistyBlueGreyAndSlateCool => 'Blue-grey and slate';

  @override
  String get sharedClearSearch => 'Clear search';

  @override
  String get sharedRetry => 'Retry';

  @override
  String get sharedBack => 'Back';

  @override
  String get sharedLegacyFilesConflictAllOriginalsAre =>
      'Legacy files conflict. All originals are unchanged.';

  @override
  String get sharedYourTasksFileIsMissing => 'Your tasks file is missing.';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Use system language';

  @override
  String get languageNote => 'Only the interface language changes.';

  @override
  String get listNoun => 'list';

  @override
  String get folderNoun => 'folder';

  @override
  String get subfolderNoun => 'subfolder';

  @override
  String get taskOverdue => 'Overdue';

  @override
  String taskOverdueDate({required String date}) {
    return 'Overdue · $date';
  }

  @override
  String taskDueDate({required String date}) {
    return 'Due · $date';
  }

  @override
  String get taskUnknownParent => 'Unresolved prerequisite';

  @override
  String get taskAfterUnknown => 'Waiting for an unresolved prerequisite';

  @override
  String get slotEmpty => 'Unrecorded';

  @override
  String slotDescription({
    required String end,
    required String start,
    required String tag,
  }) {
    return '$start to $end, $tag';
  }

  @override
  String get reminderChannel => 'Kronoblok reminders';

  @override
  String get reminderChannelBody => 'Reminders to log your time.';

  @override
  String reminderToday({required String time}) {
    return 'Next reminder around $time today';
  }

  @override
  String reminderTomorrow({required String time}) {
    return 'Next reminder around $time tomorrow';
  }

  @override
  String nextLineToday({required String time}) {
    return 'Next entry available at $time';
  }

  @override
  String nextLineTomorrow({required String time}) {
    return 'Next entry available tomorrow at $time';
  }

  @override
  String get daymarkWidgetList => 'Daymark list';

  @override
  String get daymarkDate => 'Date';

  @override
  String get daymarkLast => 'Last time';

  @override
  String get tallyAddButton => 'Add';

  @override
  String get moveAction => 'Move';

  @override
  String tallyMeasure({required String amount, required String unit}) {
    return '$amount $unit';
  }

  @override
  String get daymarkTodayOne => 'Today · Day 1';

  @override
  String daymarkTime({required String date, required String time}) {
    return '$date, $time';
  }

  @override
  String durationMixed({required String days, required String hours}) {
    return '$days d $hours h';
  }

  @override
  String durationHoursMinutes({
    required String hours,
    required String minutes,
  }) {
    return '$hours h $minutes min';
  }

  @override
  String get noRating => 'No rating';

  @override
  String get expand => 'Expand';

  @override
  String get collapse => 'Collapse';

  @override
  String get fold => 'Fold';

  @override
  String get untracked => 'Untracked';

  @override
  String restoredTitle({required String title}) {
    return 'Restored “$title”';
  }

  @override
  String archivedTitle({required String title}) {
    return 'Archived “$title”';
  }

  @override
  String get archivePage => 'Archive';

  @override
  String moveTreeExpand({required String name}) {
    return 'Expand “$name”';
  }

  @override
  String moveTreeCollapse({required String name}) {
    return 'Collapse “$name”';
  }

  @override
  String folderAdd({required String name}) {
    return 'Add folder in “$name”';
  }

  @override
  String subfolderAdd({required String name}) {
    return 'Add subfolder in “$name”';
  }

  @override
  String get taskListEmpty => 'This list is empty.';

  @override
  String get taskFolderEmpty => 'This folder is empty.';

  @override
  String get tasksHeading => 'Tasks';

  @override
  String get widgetAddTaskButton => 'Add task';

  @override
  String get reminderOff => 'Turn off reminders';

  @override
  String timeLeft({required String duration}) {
    return '$duration remaining';
  }

  @override
  String get languageEnglish => 'English (UK)';

  @override
  String get languageChinese => '简体中文';

  @override
  String get languageJapanese => '日本語';

  @override
  String get widgetDescription =>
      'Tick off or add tasks in My Day or a Plain Tasks folder, or view MochaList.';

  @override
  String get daymarkWidgetDescription => 'Days until or since a date.';

  @override
  String get daymarkListWidgetDescription =>
      'Selected entries in your chosen order.';

  @override
  String get meigenWidgetDescription => 'Show a random saved quote.';

  @override
  String get widgetOpenCalico => 'Open calico';

  @override
  String get widgetChooseFolder => 'Choose a list or folder';

  @override
  String get widgetSetup => 'Choose a data folder in calico.';

  @override
  String get widgetDaysLeft => 'days until';

  @override
  String get widgetDayLeft => 'day until';

  @override
  String get widgetDaysAgo => 'days since';

  @override
  String get widgetDayAgo => 'day since';

  @override
  String widgetPickPosition({required int n}) {
    return 'Position $n';
  }

  @override
  String get calendarMonShort => 'Mon';

  @override
  String get calendarMonFull => 'Monday';

  @override
  String get calendarTueShort => 'Tue';

  @override
  String get calendarTueFull => 'Tuesday';

  @override
  String get calendarWedShort => 'Wed';

  @override
  String get calendarWedFull => 'Wednesday';

  @override
  String get calendarThuShort => 'Thu';

  @override
  String get calendarThuFull => 'Thursday';

  @override
  String get calendarFriShort => 'Fri';

  @override
  String get calendarFriFull => 'Friday';

  @override
  String get calendarSatShort => 'Sat';

  @override
  String get calendarSatFull => 'Saturday';

  @override
  String get calendarSunShort => 'Sun';

  @override
  String get calendarSunFull => 'Sunday';

  @override
  String get calendarMonth1 => 'January';

  @override
  String get calendarMonth2 => 'February';

  @override
  String get calendarMonth3 => 'March';

  @override
  String get calendarMonth4 => 'April';

  @override
  String get calendarMonth5 => 'May';

  @override
  String get calendarMonth6 => 'June';

  @override
  String get calendarMonth7 => 'July';

  @override
  String get calendarMonth8 => 'August';

  @override
  String get calendarMonth9 => 'September';

  @override
  String get calendarMonth10 => 'October';

  @override
  String get calendarMonth11 => 'November';

  @override
  String get calendarMonth12 => 'December';

  @override
  String get daymarkReset => 'Reset';

  @override
  String get daymarkResettable => 'Resettable';

  @override
  String daymarkResetDone({required String title}) {
    return 'Reset “$title”';
  }

  @override
  String get daymarkMoreOften => 'More often';

  @override
  String get daymarkLessOften => 'Less often';

  @override
  String get daymarkShowAs => 'Show as';

  @override
  String get daymarkStyleNumber => 'Number';

  @override
  String get daymarkStyleBar => 'Bar';

  @override
  String get daymarkStyleBlocks => 'Blocks';

  @override
  String get daymarkDaily => 'Daily';

  @override
  String get daymarkWeekly => 'Weekly';

  @override
  String get daymarkUnitSeconds => 'Seconds';

  @override
  String get daymarkUnitMinutes => 'Minutes';

  @override
  String get daymarkUnitHours => 'Hours';

  @override
  String get daymarkUnitDays => 'Days';

  @override
  String get daymarkUnitWeeks => 'Weeks';

  @override
  String get daymarkUnitYears => 'Years';

  @override
  String daymarkEveryDays({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryWeeks({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n weeks',
      one: 'Every week',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryMonths({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n months',
      one: 'Every month',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryYears({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n years',
      one: 'Every year',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryWeekday({required String days}) {
    return 'Every $days';
  }

  @override
  String daymarkEveryWeeksOn({required int n, required String days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Every $n weeks',
      one: 'Every week',
    );
    return '$_temp0 on $days';
  }

  @override
  String daymarkWeekdayList({required String days, required String last}) {
    return '$days and $last';
  }

  @override
  String get emojiChoose => 'Choose an emoji';

  @override
  String get emojiSearch => 'Search';

  @override
  String get emojiNoneFound => 'No emoji found';

  @override
  String get emojiNone => 'No emoji';

  @override
  String get emojiSmileys => 'Smileys';

  @override
  String get emojiPeople => 'People';

  @override
  String get emojiNature => 'Animals and nature';

  @override
  String get emojiFood => 'Food and drink';

  @override
  String get emojiPlaces => 'Places and weather';

  @override
  String get emojiActivities => 'Activities';

  @override
  String get emojiObjects => 'Objects';

  @override
  String get emojiSymbols => 'Symbols';

  @override
  String get meigenLook => 'Emoji, colour and pattern';

  @override
  String get meigenPattern => 'Pattern';

  @override
  String get meigenNoPattern => 'No pattern';

  @override
  String get patternDots => 'Dots';

  @override
  String get patternStripes => 'Stripes';

  @override
  String get patternGrid => 'Grid';

  @override
  String get patternWaves => 'Waves';

  @override
  String get patternConfetti => 'Confetti';

  @override
  String daymarkSecondsUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'seconds until',
      one: 'second until',
    );
    return '$_temp0';
  }

  @override
  String daymarkSecondsSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'seconds since',
      one: 'second since',
    );
    return '$_temp0';
  }

  @override
  String daymarkMinutesUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'minutes until',
      one: 'minute until',
    );
    return '$_temp0';
  }

  @override
  String daymarkMinutesSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'minutes since',
      one: 'minute since',
    );
    return '$_temp0';
  }

  @override
  String daymarkHoursUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'hours until',
      one: 'hour until',
    );
    return '$_temp0';
  }

  @override
  String daymarkHoursSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'hours since',
      one: 'hour since',
    );
    return '$_temp0';
  }

  @override
  String daymarkWeeksUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'weeks until',
      one: 'week until',
    );
    return '$_temp0';
  }

  @override
  String daymarkWeeksSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'weeks since',
      one: 'week since',
    );
    return '$_temp0';
  }

  @override
  String daymarkWeeksDaysUntil({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'weeks',
      one: 'week',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 $_temp1 until';
  }

  @override
  String daymarkWeeksDaysSince({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'weeks',
      one: 'week',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 $_temp1 since';
  }

  @override
  String daymarkYearsUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'years until',
      one: 'year until',
    );
    return '$_temp0';
  }

  @override
  String daymarkYearsSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'years since',
      one: 'year since',
    );
    return '$_temp0';
  }

  @override
  String daymarkYearsDaysUntil({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'years',
      one: 'year',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 $_temp1 until';
  }

  @override
  String daymarkYearsDaysSince({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'years',
      one: 'year',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 $_temp1 since';
  }
}
